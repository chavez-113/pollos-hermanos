# nombre: (claro, oscuro)
COL = {
 "fondo": ("#F5EFE3", "#14120E"),
 "superficie": ("#FFFBF4", "#1E1B16"),
 "superficie-alta": ("#FFFFFF", "#29251F"),
 "superficie-presionada": ("#EDE3D0", "#36312A"),
 "texto": ("#2A2218", "#F2EBDD"),
 "texto-suave": ("#6F624E", "#B0A590"),
 "borde": ("#E4D8C2", "#3A342B"),
 "oro": ("#8A5E0C", "#E8B84A"),
 "oro-presionado": ("#704C08", "#F2CB70"),
 "sobre-oro": ("#FFF9EC", "#1D1606"),
 "oro-suave": ("#F6E4B4", "#46381A"),
 "sobre-oro-suave": ("#4A3405", "#F6E4B4"),
 "victoria": ("#2F7140", "#7CCB8C"),
 "victoria-suave": ("#DCEFD9", "#1F3523"),
 "derrota": ("#AE3429", "#F2897C"),
 "derrota-suave": ("#F7DCD6", "#3E201C"),
 "aviso": ("#955A06", "#F0B35A"),
 "aviso-suave": ("#FBE9C9", "#3F2E12"),
 "info": ("#3F6389", "#94B6DB"),
 "info-suave": ("#DCE7F3", "#1E2A38"),
 "fase2": ("#6A4C9C", "#C3A8EE"),
 "fase2-suave": ("#ECE3F8", "#2E2540"),
 "graf/1": ("#B07F1A", "#E8B84A"),
 "graf/2": ("#3F6389", "#94B6DB"),
 "graf/3": ("#2F7140", "#7CCB8C"),
 "graf/4": ("#A2482F", "#EE9A7E"),
 "graf/5": ("#6A4C9C", "#C3A8EE"),
}
def lum(h):
    h=h.lstrip('#'); r,g,b=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    f=lambda c: c/12.92 if c<=0.03928 else ((c+0.055)/1.055)**2.4
    return 0.2126*f(r)+0.7152*f(g)+0.0722*f(b)
def cr(a,b):
    la,lb=sorted([lum(a),lum(b)],reverse=True); return (la+0.05)/(lb+0.05)
if __name__=='__main__':
    pairs=[("texto","fondo"),("texto-suave","fondo"),("texto-suave","superficie"),("oro","fondo"),("oro","superficie"),("sobre-oro","oro"),
           ("sobre-oro-suave","oro-suave"),("victoria","superficie"),("derrota","superficie"),("aviso","superficie"),("info","superficie"),
           ("victoria","victoria-suave"),("derrota","derrota-suave"),("aviso","aviso-suave"),("info","info-suave"),("fase2","fase2-suave"),("fase2","superficie")]
    for a,b in pairs:
        for m in (0,1):
            v=cr(COL[a][m],COL[b][m]); print(f"{a}/{b} {'claro' if m==0 else 'oscuro'}: {v:.2f}{'  <4.5!' if v<4.5 else ''}")
