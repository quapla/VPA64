# ==== 4.1.71: version ====
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.70';", "Version = '4.1.71';", s)
save(f, s)
