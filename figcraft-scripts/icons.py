import fc, json
REG = ["sword","shield","trophy","castle-turret","house-line","users-three","chart-line-up","star","clock","fire","crown","medal",
 "caret-left","caret-right","caret-down","caret-up","bell","gear-six","megaphone","target","lock-simple","whatsapp-logo","share-network",
 "copy","magnifying-glass","funnel-simple","sort-descending","calendar-blank","x","check","warning","hourglass-medium","lightning",
 "coins","hammer","flag","user","user-circle","sign-in","eye","moon","sun","arrows-clockwise","link","arrow-square-out","chat-circle-dots",
 "push-pin","plus","pencil-simple","trash","list-checks","timer","skull","handshake","trend-up","trend-down","swap","scales",
 "identification-card","squares-four","crosshair","check-circle","x-circle","info","rocket-launch","shield-star","user-switch",
 "broadcast","dots-three","arrow-right","arrow-up","arrow-down","heart","map-trifold","sparkle","wifi-high","battery-full","cell-signal-full",
 "fingerprint","envelope-simple","google-logo","device-mobile","bell-ringing","hand-pointing","drag-handle","seal-check","shuffle","sliders-horizontal","sign-out","calendar-check"]
DUO = ["sword","shield","trophy","castle-turret","crown","star","fire","medal","target","megaphone","users-three","coins","hammer","shield-star","lightning","handshake","rocket-launch","bell-ringing"]
cmds=[]; names=[]
x=40
for n in REG:
    cmds.append({"command":"icons.insert","params":{"library":"phosphor","name":n,"variant":"regular","size":24,"color":"#2A2218","x":x,"y":40}}); names.append(n); x+=40
x=40
for n in DUO:
    cmds.append({"command":"icons.insert","params":{"library":"phosphor","name":n,"variant":"duotone","size":24,"color":"#2A2218","x":x,"y":100}}); names.append(n+"-duo"); x+=40
cmds.append({"command":"icons.insert","params":{"library":"phosphor","name":"star","variant":"fill","size":24,"color":"#2A2218","x":40,"y":160}}); names.append("star-fill")
fc.cmd("page.select", id=2)
r=fc.batch(cmds,label="Íconos",onError="continue")
ids={}; bad=[]
for n,x in zip(names,r):
    if x.get("ok"): ids[n]=x["result"]["id"]
    else: bad.append((n,str(x)[:150]))
print("bad",bad)
comps=fc.cmd("component.createMultiple", ids=list(ids.values()))
print(str(comps)[:300])
cids=comps["ids"]
ICON=dict(zip(ids.keys(),cids))
# rename to icono/<name>
fc.batch([{"command":"node.set","params":{"ids":[c],"props":{"name":"icono/"+n}}} for n,c in ICON.items()],label="nombres")
json.dump(ICON,open("icons.json","w"),indent=0)
print(len(ICON))
