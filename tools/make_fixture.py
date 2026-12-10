import json,sys
from pathlib import Path
import numpy as np,torch,onnxruntime as ort
import argparse
parser=argparse.ArgumentParser(description="Prepare a synthetic iOS inference parity fixture from pinned upstream sources")
parser.add_argument("source", type=Path)
parser.add_argument("checkpoint", type=Path)
parser.add_argument("model", type=Path)
parser.add_argument("destination", type=Path)
args=parser.parse_args()
root=args.source.resolve()
sys.path.insert(0,str(root/'server/tests'))
sys.path.insert(0,str(root/'server'))
from test_server import _pack_obs_frame
from infer import load_model
from spire.proto import parse_frame
model=load_model(args.checkpoint,device=torch.device('cpu'),vocab_dir=root/'vocab')
frame=_pack_obs_frame(vocab_hash=model.vocab.hash,catalog_hash=model.catalog.hash)
from spire import schema as S
from spire.proto import fnv1a32
import struct
base=parse_frame(frame)
header=bytearray(frame[:4*S.HEADER_LEN])
global_data=frame[4*S.HEADER_LEN:4*(S.HEADER_LEN+S.GLOBAL_LEN)]
directory=bytearray()
body=bytearray()
for tid in range(S.N_TABLES):
    table=base.table(tid)
    if tid in (S.Table.MAP_NODES,S.Table.SEATS,S.Table.CARDS):
        table=np.zeros((1,S.N_COLS[tid]),dtype='<i4')
    raw=table.tobytes()
    directory.extend(struct.pack('<5I',tid,len(table),S.N_COLS[tid],S.DATA_OFFSET+len(body),fnv1a32(raw)))
    body.extend(raw)
frame=header+global_data+directory+body
for tid,cols in zip((S.FORECAST_TABLE,*S.CALC_TABLES),(S.FORECAST_N_COLS,*S.CALC_N_COLS)):
    frame.extend(struct.pack('<5I',tid,0,cols,len(frame)+20,fnv1a32(b'')))
struct.pack_into('<I',frame,4*int(S.H.N_TABLES),S.N_TABLES+4)
struct.pack_into('<I',frame,4*int(S.H.FRAME_BYTES),len(frame))
frame=bytes(frame)
b=model.tok.collate([model.tok.encode(parse_frame(frame))])
sess=ort.InferenceSession(str(args.model))
fixture=args.destination
fixture.mkdir(parents=True, exist_ok=False)
(fixture/'combat.obs').write_bytes(frame)
configs=[]
for inp in sess.get_inputs():
 x=b[inp.name].numpy()
 (fixture/(inp.name+'.bin')).write_bytes(x.tobytes())
 configs.append(dict(name=inp.name,shape=x.shape))
with torch.inference_mode():
 pred=model.net(b)
 logits=pred['logits'][0,:2].tolist()
 exp=dict(inputs=configs,logits=logits,win_logit=pred['pwin_logit'].item(),value=pred['value'].item())
 print(exp['logits'],exp['win_logit'],exp['value'])
 (fixture/'case.json').write_text(json.dumps(exp,allow_nan=False))
