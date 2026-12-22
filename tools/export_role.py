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

def mobile_kernels(path):
    import onnx
    from onnx import TensorProto as T, helper
    model = onnx.load(path)
    graph = onnx.shape_inference.infer_shapes(model).graph
    types = {v.name: v.type.tensor_type.elem_type for v in [*graph.input, *graph.value_info, *graph.output]}
    nodes = []
    for node in model.graph.node:
        # ORT can lower the Fool's int16 Clip to an unsupported narrow Where.
        if node.op_type in ("Where", "Clip") and types.get(node.output[0]) in (T.INT16,T.BOOL,T.UINT8,T.INT8):
            original = node.output[0]
            for i in range(int(node.op_type == "Where"), len(node.input)):
                if not node.input[i]:
                    continue
                name = original + "_arm" + str(i)
                nodes.append(helper.make_node("Cast",[node.input[i]],[name],to=T.INT32))
                node.input[i] = name
            node.output[0] = original + "_wide"
            nodes.append(node)
            nodes.append(helper.make_node("Cast",[node.output[0]],[original],to=types[original]))
        else:
            nodes.append(node)
    del model.graph.node[:]
    model.graph.node.extend(nodes)
    onnx.save(model,path)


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
    def bool_binary(original):
        def convert(lhs, rhs):
            if isinstance(rhs, bool):
                rhs = torch.tensor(rhs, device=lhs.device, dtype=torch.bool)
            return original(lhs, rhs)
        return convert
    for op in ("__and__", "__or__", "__rand__", "__ror__"):
        setattr(torch.Tensor, op, bool_binary(getattr(torch.Tensor, op)))
    # The crystal grid uses unit-stride sliding windows after padding. The legacy
    # exporter loses the padded dimensions, so express unfold with standard slices.
    def sliding_window(x, dimension, size, step):
        if step != 1:
            raise ValueError("Expected unit-stride crystal windows")
        length = x.size(dimension) - size + 1
        return torch.stack([x.narrow(dimension, i, length) for i in range(size)], dim=-1)
    torch.Tensor.unfold = sliding_window
    # Explicitly broadcast the map multiplier over the six route columns.
    # Implicit slice assignment would freeze the traced token count (20).
    original_setitem = torch.Tensor.__setitem__
    def assign(x, key, value):
        if (isinstance(key, tuple) and len(key) == 2 and all(isinstance(k, slice) for k in key)
                and key == (slice(None), slice(0, 6)) and isinstance(value, torch.Tensor)
                and value.dim() == 2 and value.size(1) == 1):
            value = torch.cat([value] * 6, dim=1)
        return original_setitem(x, key, value)
    torch.Tensor.__setitem__ = assign
    original_scatter = torch.Tensor.scatter_
    def scatter_tensor(self, dim, index, src, *extra, **kw):
        if isinstance(src, (bool, int, float)):
            src = torch.full_like(index, int(src) if isinstance(src, bool) else src, dtype=self.dtype)
        return original_scatter(self, dim, index, src, *extra, **kw)
    torch.Tensor.scatter_ = scatter_tensor
    torch.onnx.register_custom_op_symbolic('aten::index_add',scatter_add,18)
    # Calc5 joins the two packed 15-bit potion fields with an integer OR.
    def bitwise_or(g, lhs, rhs):
        from torch.onnx import symbolic_helper as sh
        return g.op("Or" if sh._is_bool(lhs) else "BitwiseOr", lhs, rhs)
    for op in ("aten::__or_", "aten::__or__", "aten::bitwise_or"):
        torch.onnx.register_custom_op_symbolic(op, bitwise_or, 18)
    # The Fool uses an integer complement to find missing melody bits.
    def bitwise_not(g, value):
        from torch.onnx import symbolic_helper as sh
        return g.op("Not" if sh._is_bool(value) else "BitwiseNot", value)
    torch.onnx.register_custom_op_symbolic("aten::bitwise_not", bitwise_not, 18)
    # These reductions always have a batch or row dimension. Avoid the legacy
    # scalar fallback, whose If branches advertise incompatible tensor ranks.
    def reduce_rows(g, tensor, dim, index, src, reduce, include_self):
        from torch.onnx import symbolic_helper as sh
        mode = sh._parse_arg(reduce, "s")
        rank = sh._get_tensor_rank(tensor)
        if rank == 0 or not sh._parse_arg(include_self, "b") or mode not in ("amin", "amax", "sum"):
            raise ValueError("Unsupported row reduction")
        return g.op("ScatterElements", tensor, index, src, axis_i=sh._parse_arg(dim, "i"),
                    reduction_s={"amin": "min", "amax": "max", "sum": "add"}[mode])
    torch.onnx.register_custom_op_symbolic("aten::scatter_reduce", reduce_rows, 18)
    dims={'types':{0:'rows'},'dest':{0:'rows'},'raw':{0:'rows'},'rel':{0:'rows'},'edges':{0:'edges'},'act_mask':{1:'actions'},'tok_mask':{1:'tokens'},'kid_mask':{0:'kids'},'var_mask':{0:'vars'},'logits':{1:'actions'}}
    torch.onnx.export(export,tuple(cases[0].values()),str(args.target),input_names=names,output_names=['logits','pwin_logit','value'],dynamic_axes=dims,opset_version=18,dynamo=False)
    mobile_kernels(args.target)
    session=ort.InferenceSession(str(args.target),providers=['CPUExecutionProvider'])
    for b,ref in zip(cases,expected):
        results=session.run(None,{i.name:b[i.name].numpy() for i in session.get_inputs()})
        for actual,wanted in zip(results,ref):
            np.testing.assert_allclose(actual,wanted,atol=1e-4,rtol=1e-4)
        print('matched', int(b['act_mask'].sum()), 'actions',np.argmax(results[0]),results[1:],flush=True)
