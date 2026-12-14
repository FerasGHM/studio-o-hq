# Gate-2 campaign: the 45 hand-made levels (fixed) interleaved with hand-picked generated levels, each renamed to what it
# contains and given a one-line design note. Usage: python3 campaign3.py <old45 levels.js> <generated levels.js> <out levels.js>
import sys,re,json
OLD,GEN,OUT=(sys.argv[1:4]+[None]*3)[:3]
import os; H=os.path.dirname(os.path.abspath(__file__)); OLD=OLD or H+"/handmade45.js"; GEN=GEN or H+"/generated80.js"; OUT=OUT or H+"/../../src/levels.js"
def lines(p):
    L=open(p).read().split('\n')
    return [l for l in L if l.startswith('  {"') or l.startswith('  { name')]
old=lines(OLD); gen=lines(GEN)
assert len(old)==45 and len(gen)==80
# (source, index 1-based, new name or None to keep, design note)
W1=[
 ('o',1,None,'Hold to aim, tap to launch: one throw straight to the goal.'),
 ('o',2,None,'One planet in the middle: catch its ring, then throw again.'),
 ('o',7,None,'A mine sits on the straight line: throw around it.'),
 ('o',3,None,'Three hops that zig up and down, so each throw points a new way.'),
 ('o',5,None,'A giant planet with a wide, slow ring: an easy breather.'),
 ('o',6,None,'Four hops up over a ridge and back down to the goal.'),
 ('o',4,None,'Two small planets with short rings that come round fast.'),
 ('o',8,None,'Four mines ring the middle planet: find the clear lane.'),
 ('o',9,None,'A mine splits the route: go over the top or under the bottom.'),
 ('g',10,'Twin Pebbles','Four hops drifting down to the right, with two mines just off the line.'),
 ('o',10,None,'The goal is behind you: double back past a mine.'),
 ('g',12,'Uphill','A four-hop climb up and to the right with one mine on the way.'),
 ('o',11,None,'The middle planet spins backwards: read its arrow before you launch.'),
 ('g',14,'Thread It','Five hops over a hump; one mine waits where the throw must thread past.'),
 ('g',16,'Kite Line','Up, then down a kite string of planets; two of them spin backwards.'),
 ('o',12,None,'Weave left and right around three mines on a four-hop slalom.'),
 ('g',13,'Backspin','Four planets in a straight row and three spin backwards; one mine on the row.'),
 ('g',17,'Zigzag','A zigzag climb where one planet spins the other way.'),
 ('g',18,'Long Haul','Five long, flat hops to the right; one mine sits near the end.'),
 ('o',13,None,'Two small rings squeezed between two mines: short, exact throws.'),
 ('g',20,'Arrow Arch','An arch of four planets, three spinning backwards: watch every arrow.'),
 ('g',23,'Sunspot','A zigzag with one tiny planet whose short ring needs a quick throw.'),
 ('o',14,None,'Four hops spiral inward around two mines to a goal near the start.'),
 ('g',24,'Halo Hop','A straight run over two small, backward-spinning planets.'),
 ('g',25,'Hairpin','Climb up, then hairpin back down; two backward spinners flip the throw.'),
 ('g',26,'Sunrise Run','Seven hops, three on small planets: the belt\'s first long route.'),
 ('o',15,None,'The belt\'s exam: backward spin and three mines across four hops.'),
 ('g',27,'Mine Pair','Six hops with two mines flanking the middle and one small planet between them.'),
 ('g',29,'Three Mines','Six hops over a wave with three mines and three backward spinners.'),
 ('g',30,'Switchback','The belt\'s last run: six hops up and down across a wide gap, two mines.'),
]
W2=[
 ('o',16,None,'The middle planet drifts up and down: launch when it comes close.'),
 ('o',17,None,'A planet ferries back and forth across the gap: catch it on the near side.'),
 ('g',32,'Crossing','Six hops; one planet slides across and one rides up and down.'),
 ('o',18,None,'Two mines patrol the gap: wait for them to pass, then go.'),
 ('g',39,'Side Slide','Two planets slide side to side on a seven-hop run with one fixed mine.'),
 ('o',19,None,'A sweeper circles wide around the middle planet: land after it passes.'),
 ('g',34,'Tidal Drift','Two planets wheel in small circles and one bobs: throw as the next swings in.'),
 ('o',20,None,'A planet waltzes in a circle: catch it on the near side of its loop.'),
 ('g',43,'Searchlight','Five moving planets and one sweeper circling like a searchlight.'),
 ('o',21,None,'The middle ring blinks on and off: arrive while it is lit.'),
 ('g',55,'Petal Fall','A long fall downward: one planet circles, one bobs, one ring blinks.'),
 ('o',22,None,'Two moving mines cross the lane out of step: slip through the gap.'),
 ('g',50,'Flicker','Four moving planets and one blinking ring, with a mine on the route.'),
 ('o',23,None,'Two planets rise and fall like lifts: ride them up to the goal.'),
 ('g',47,'Watchtower','Two sweepers stand guard on a seven-hop route with a bobbing and a circling planet.'),
 ('o',24,None,'Two sweepers circle two planets: time each landing between them.'),
 ('g',54,'Rose Window','Two planets circle like a rose window around one blinking ring.'),
 ('o',25,None,'Two sweepers circle the start: pick the upper or lower petal.'),
 ('g',48,'Mine Alley','Two mines and one sweeper line a seven-hop run; one planet bobs.'),
 ('o',26,None,'Two rings blink on a steady beat: count the rhythm, then throw.'),
 ('g',44,'Spin Cycle','One planet circles, two slide; a sweeper and a mine guard the middle.'),
 ('g',52,'Strobe','Two blinking rings and two sliding planets: match both rhythms.'),
 ('g',46,'Lantern Loop','Two sliding planets, a mine, and a sweeper looping a planet like a lantern.'),
 ('o',27,None,'Two small planets ride a wide carousel around a big mine.'),
 ('g',38,'Rush Hour','Seven hops through four moving planets, two bobbing and two circling.'),
 ('g',53,'Clock Tower','A steep climb past three blinking rings that tick like clocks.'),
 ('o',28,None,'Two planets shuttle side to side while a mine bobs between them.'),
 ('g',56,'Night Ferry','Three moving planets and two blinking rings, down and back up.'),
 ('g',58,'Rose Gate','Two sweepers guard the gate; one blinking ring and two moving planets.'),
 ('o',29,None,'A blinking ring, a bobbing mine and a sweeper on one four-hop path.'),
 ('g',59,'Night Market','Everything moves: a bobbing, circling and sliding planet, a blink, a mine and a sweeper.'),
 ('g',60,'Thornway','Four moving planets in a down-up-down line, one blinking ring and one mine.'),
 ('g',62,'Bramble','Three sweepers, three bobbing planets, a blinking ring and a mine.'),
 ('g',64,'Petal Storm','Two blinking rings and two sweepers on a long, flat seven-hop run.'),
 ('o',30,None,'The nebula\'s heart: two bobbing planets and two sweepers around a big one.'),
 ('g',63,'Bloom Line','The last nebula run: four moving planets over seven long hops.'),
]
W3=[
 ('o',31,None,'A black hole bends the throw: aim wide and let it curve you in.'),
 ('o',32,None,'The goal is below you: hook round the black hole to get there.'),
 ('g',66,'Long Detour','A black hole beside a seven-hop route bends every throw that passes it.'),
 ('o',33,None,'A mine wall blocks the way: fly into the wormhole to skip it.'),
 ('o',34,None,'A black hole sits on the straight line: take the long way round.'),
 ('o',35,None,'Two black holes pull from both sides: fly straight between them.'),
 ('g',65,'Three Wells','Three black holes along a zigzag: keep to the outside of each pull.'),
 ('o',36,None,'A wormhole links the bottom to the goal\'s side: use it or go over.'),
 ('o',39,None,'Loop around the black hole to drop onto the goal below the start.'),
 ('o',37,None,'Two hops skirt the rim of a strong black hole.'),
 ('o',38,None,'A small black hole on one side, a patrolling mine on the other.'),
 ('o',40,None,'A bobbing planet, a black hole and a wormhole that jumps you ahead.'),
 ('g',73,'Undertow','Four moving planets drift past a black hole; a blink, a mine and a sweeper on top.'),
 ('g',68,'Rabbit Hole','Four black holes, a wormhole and a mine on a seven-hop route.'),
 ('o',41,None,'Two blinking rings, out of step, beside a black hole.'),
 ('g',74,'Keyhole','A black hole, a wormhole and a sweeper on an eight-hop run with three moving planets.'),
 ('o',42,None,'Thread the gap between two black holes; a sweeper guards the goal.'),
 ('o',43,None,'The goal hides behind a huge planet: swing round it or take the wormhole.'),
 ('o',44,None,'Two sliding planets drift past a black hole to a guarded goal.'),
 ('g',79,'Starfall','Two black holes, a wormhole, two blinking rings, a mine and a sweeper.'),
 ('o',45,None,'The crown: backward spin, a blink, a black hole, a wormhole, a mine and a sweeper.'),
]
def emit(src,i,name,note):
    if src=='o':
        l=old[i-1]
        if name: l=re.sub(r"name: '[^']*'",f"name: {json.dumps(name)}",l,1)
        return re.sub(r"(name: (?:'[^']*'|\"[^\"]*\"))",lambda m:m.group(1)+', note: '+json.dumps(note),l,1).rstrip(',')
    d=json.loads(gen[i-1].strip().rstrip(','))
    d={'name':name or d['name'],'note':note,**{k:v for k,v in d.items() if k!='name'}}
    return '  '+json.dumps(d,separators=(',',':'))
names=[]
for W in (W1,W2,W3):
    for s,i,n,_ in W: names.append(n or re.search(r"name: '([^']*)'",old[i-1]).group(1))
dup=[n for n in set(names) if names.count(n)>1]; assert not dup, dup
src=open(GEN).read(); head=src[:src.index('export const WORLDS')]
head=head.split('\n'); head=[h for h in head if not h.startswith('//')]
a,b,c=len(W1),len(W2),len(W3)
out=['// Campaign levels. Units: world px, y grows downward. 45 levels are the hand-made set-pieces; the others were drafted',
     '// with tools/gen.mjs, then hand-picked, renamed for what they contain and given a design note (tools/retune/campaign3.py).',
     '// Every level carries `note`: one line on what it asks of the player. World 1 teaches mines and backward spin;',
     '// world 2 adds motion, sweepers and blinking rings; world 3 adds black holes and wormholes.']
out+= [h for h in head if h.strip()]
out.append("const M = (x, y, r = 16, path) => ({ x, y, r, path });")
out+=['','export const WORLDS = [',f"  {{ id: 0, name: 'Dawn Belt', from: 0, to: {a} }},",f"  {{ id: 1, name: 'Rose Nebula', from: {a}, to: {a+b} }},",f"  {{ id: 2, name: 'Ion Deep', from: {a+b}, to: {a+b+c} }},",'];','','export const LEVELS = [']
for k,W in enumerate((W1,W2,W3)):
    out.append(f'  // ---------------- World {k+1} ----------------')
    for e in W: out.append(emit(*e)+',')
out.append('];')
open(OUT,'w').write('\n'.join(out)+'\n')
print('worlds',a,b,c,'total',a+b+c)
