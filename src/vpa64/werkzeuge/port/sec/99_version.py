# ==== 4.1.72: version ====
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.70';", "Version = '4.1.72';", s)
save(f, s)
