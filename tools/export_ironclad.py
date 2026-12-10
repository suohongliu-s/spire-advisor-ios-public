import argparse
from pathlib import Path
import sys
parser = argparse.ArgumentParser()
parser.add_argument('source',type=Path)
parser.add_argument('checkpoint',type=Path)
parser.add_argument('target',type=Path)
args=parser.parse_args()
sys.path.insert(0,str(args.source.resolve()/'server'))
import numpy as np
import torch
import onnxruntime as ort
import infer
from spire import model
from spire.tokenize import Ent, Sample
from spire.history import history_width

def sample(m, n, seed):
    rng=np.random.default_rng(seed)
    types=[Ent.GLOBAL,Ent.DECISION,Ent.SEAT,Ent.CREATURE]+[Ent.CARD]*n+[Ent.POWER]*2+[Ent.VAR]*3+[Ent.ACTION]*(n+1)
    t=4+n
    raw=rng.integers(0,4,(len(types),m.tok.width),dtype=np.int16)
    rel=np.full((len(types),3),-1,np.int16)
    rel[t:t+2,0]=3
    rel[t+2:t+5,0]=4
    rel[t+5:t+5+n,0]=np.arange(4,t)
    rel[t+5:t+5+n,1]=3
    ed=np.array([[4,3,0],[3,4,1]],np.int16)
    s=Sample(np.array(types,np.int8),raw,rel,ed,np.array([0,1,2,0,0,0],np.int16),(t,2,3,n+1),np.zeros(history_width(m.tok.width),np.int16))
    return m.tok.collate([s])

# These two inference-time equivalents preserve pooling with repeated owner rows.
def scatter_add(g, tensor, dim, index, src, alpha=None):
    from torch.onnx import symbolic_helper as sh
    axis=sh._parse_arg(dim,'i')
    if axis!=0 or (alpha is not None and sh._parse_arg(alpha,'f')!=1):
        raise ValueError('unexpected index_add signature')
    idx=g.op('Unsqueeze',index,g.op('Constant', value_t=torch.tensor([-1])))
    return g.op('ScatterND',tensor,idx,src,reduction_s='add')

class Export(torch.nn.Module):
    def __init__(self, net, names):
        super().__init__()
        self.net=net
        self.names=names
    def forward(self,*inputs):
        y=self.net(dict(zip(self.names,inputs)))
        return y['logits'],y['pwin_logit'],y['value']

m=infer.load_model(args.checkpoint, device=torch.device('cpu'),vocab_dir=args.source/'vocab')
cases=[sample(m,n,s) for n,s in [(3,12),(7,23),(31,54)]]
with torch.inference_mode():
    names=list(cases[0])
    export=Export(m.net,names).eval()
    def run(batch):
        return export(*(batch[k] for k in names))
    expected=[[v.numpy().copy() for v in run(b)] for b in cases]
    model.embedding_bag_sum=lambda ids,table,atomic: (table[ids]*(ids!=0).unsqueeze(-1)).sum(1)
    torch.onnx.register_custom_op_symbolic('aten::index_add',scatter_add,18)
    dims={'types':{0:'rows'},'dest':{0:'rows'},'raw':{0:'rows'},'rel':{0:'rows'},'edges':{0:'edges'},'act_mask':{1:'actions'},'tok_mask':{1:'tokens'},'kid_mask':{0:'kids'},'var_mask':{0:'vars'},'logits':{1:'actions'}}
    torch.onnx.export(export,tuple(cases[0].values()),str(args.target),input_names=names,output_names=['logits','pwin_logit','value'],dynamic_axes=dims,opset_version=18,dynamo=False)
    session=ort.InferenceSession(str(args.target),providers=['CPUExecutionProvider'])
    for b,ref in zip(cases,expected):
        results=session.run(None,{i.name:b[i.name].numpy() for i in session.get_inputs()})
        for actual,wanted in zip(results,ref):
            np.testing.assert_allclose(actual,wanted,atol=1e-4,rtol=1e-4)
        print('matched', int(b['act_mask'].sum()), 'actions',np.argmax(results[0]),results[1:],flush=True)
