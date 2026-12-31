"""Optional synthetic input generator. Python 3 standard library only."""
from pathlib import Path
import sys

root = Path(sys.argv[1])
root.mkdir(parents=True, exist_ok=False)


def row(width, fields):
    line = [' '] * width
    for pos, value in fields.items():
        value = str(value)
        assert pos >= 1 and pos + len(value) - 1 <= width
        line[pos-1:pos-1+len(value)] = value
    return ''.join(line) + '\n'


def put(name, lines):
    (root / (name + '.txt')).write_text(''.join(lines), encoding='ascii')


cases = []
for i in range(1, 10):
    year = {1: 2015, 2: 2016, 3: 2017}.get(i, 2019)
    cases.append(row(829, {1: f'T{i}', 16:'01', 28: 77 if i==2 else 68,
        34:'00', 36:'12' if i==4 else '06', 38:year, 53:'C329' if i!=9 else 'C039',
        58:8070, 62:3, 201:'10' if i==7 else '00', 336:'000', 339:'720',
        382:'3', 397:'M0', 446:'1' if i==8 else '0', 461:'4A', 693:'05'}))
put('seer', cases)
sources = {'carrier':(557,146,162), 'outpatient':(439,58,91),
           'ma_carrier':(165,82,98), 'ma_outpatient':(156,60,84)}
for y in range(2015, 2021):
    rows = []
    for i in range(1, 10):
        plan = 'C'*12 if i==2 or (i==4 and y==2020) else '0'*12
        rows.append(row(114,{1:f'T{i}',16:y,91:'333330333333' if i==6 else '3'*12,103:plan}))
    put(f'mbsf_{y}',rows)
    put(f'medpar_{y}',[row(2315,{1:'T1',106:'S',149:f'{y}0601',157:f'{y}0603'})])
    for source,(width,date,code) in sources.items():
        rows = [row(width,{1:'DUMMY',date:f'{y}0101',code:'99213'})]
        def add(i, md, hcpcs, mod=''):
            rows.append(row(width,{1:f'T{i}',date:f'{y}{md}',code:hcpcs,code+5:mod}))
        if source=='carrier' and y==2015:
            add(1,'0601','77385')
            add(1,'0502','J9060')
            add(1,'0502','J9060')
            add(1,'0607','J9045')
            add(1,'0607','77427')
        if source=='ma_carrier' and y==2016:
            add(2,'0602','J9055')
        if source=='ma_outpatient' and y==2016:
            add(2,'0602','77407')
        if source=='outpatient' and y==2017:
            add(3,'0601','77427')
            add(3,'0601','96413')
        if source=='outpatient' and y==2019:
            add(4,'1229','77412')
            add(5,'0601','77412')
            add(5,'0601','J9060','JW')
            add(5,'0701','77412')
            add(5,'0701','J9060')
            add(6,'0601','77412')
        if source=='ma_carrier' and y==2020:
            add(4,'0103','77386')
            add(4,'0103','J9060')
        put(f'{source}_{y}',rows)
