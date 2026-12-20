M=(1<<64)-1
def mix(a,b,c):
    a=(a-b-c)&M; a^=c>>43
    b=(b-c-a)&M; b^=(a<<9)&M
    c=(c-a-b)&M; c^=b>>8
    a=(a-b-c)&M; a^=c>>38
    b=(b-c-a)&M; b^=(a<<23)&M
    c=(c-a-b)&M; c^=b>>5
    a=(a-b-c)&M; a^=c>>35
    b=(b-c-a)&M; b^=(a<<49)&M
    c=(c-a-b)&M; c^=b>>11
    a=(a-b-c)&M; a^=c>>12
    b=(b-c-a)&M; b^=(a<<18)&M
    c=(c-a-b)&M; c^=b>>22
    return a,b,c
def idstring(s,level=0):
    k=s.encode() if isinstance(s,str) else s
    n=len(k); a=b=level; c=0x9e3779b97f4a7c13
    i=0; L=n
    while L>=24:
        a=(a+int.from_bytes(k[i:i+8],'little'))&M
        b=(b+int.from_bytes(k[i+8:i+16],'little'))&M
        c=(c+int.from_bytes(k[i+16:i+24],'little'))&M
        a,b,c=mix(a,b,c); i+=24; L-=24
    c=(c+n)&M
    t=k[i:]
    # tail per lookup8.c
    for j in range(L-1,-1,-1):
        if j>=16: c=(c+(t[j]<<(8*(j-16+1))))&M
        elif j>=8: b=(b+(t[j]<<(8*(j-8))))&M
        else: a=(a+(t[j]<<(8*j)))&M
    a,b,c=mix(a,b,c)
    return c
