# ==== 4.1.84: version ====
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.70';", "Version = '4.1.84';", s)
save(f, s)
