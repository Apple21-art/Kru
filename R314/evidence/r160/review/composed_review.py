exec(open(__file__.replace('composed_review.py','scalar_review.py')).read().split('rng=random.Random')[0])
rng=random.Random(160061)
rows=[]
for mod,name,ref,rtol,atol in [('compact','exp',math.exp,3e-13,value(1)),('power','pow',math.pow,4e-12,value(1)),('hyperbolic','sinh',math.sinh,4e-13,value(1)),('hyperbolic','cosh',math.cosh,4e-13,value(1)),('hyperbolic','tanh',math.tanh,4e-13,value(1)),('spec','normal_pdf',lambda x: math.exp(-x*x/2)/math.sqrt(2*math.pi),5e-13,value(1)),('spec','erf',math.erf,0,2e-7),('spec','erfc',math.erfc,0,2e-7),('log','log1p',math.log1p,3e-15,value(1))]:
 local=[]
 try:f=kernel(mod,name,['u64']*(2 if name=='pow' else 1))
 except Exception as e:
  rows.append(dict(fn=name,compile_error=str(e)));print(name,'compile error',e,flush=True);continue
 worst=0
 for i in range(100000):
  if name=='pow':xs=[value(rng.randrange(1,0x7ff0000000000000)),rng.uniform(-32,32)]
  elif name=='exp':xs=[rng.uniform(-746,710)]
  elif mod=='hyperbolic':xs=[rng.uniform(-711,711) if i%2 else value(rng.randrange(0x7ff0000000000000))*(-1 if i%4 else 1)]
  elif name=='log1p':xs=[rng.uniform(-1,1) if i%2 else value(rng.randrange(0x7ff0000000000000))]
  else:xs=[rng.uniform(-40,40) if i%2 else value(rng.randrange(0x7ff0000000000000))*(-1 if i%4 else 1)]
  try:w=ref(*xs)
  except OverflowError:w=math.copysign(math.inf,xs[0]) if name=='sinh' else math.inf
  got=value(f(*map(bits,xs)))
  err=abs(got-w) if math.isfinite(w) else 0 if got==w else math.inf
  if not math.isfinite(got) and math.isfinite(w):err=math.inf
  tol=abs(w)*rtol+atol
  ratio=err/tol if tol else 0 if not err else math.inf
  worst=max(worst,ratio)
  if ratio>1 and len(local)<10:local.append(dict(inputs=xs,input_bits=list(map(bits,xs)),actual=got,expected=w,error=err,tolerance=tol))
 rows.append(dict(fn=name,cases=100000,max_tolerance_ratio=worst,failures=local));print(name,worst,local[:1],flush=True)
 (D/'composed-review.json').write_text(json.dumps(dict(rows=rows,meta=meta),indent=2)+'\n')
