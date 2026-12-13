import sys, glob, xml.etree.ElementTree as ET
def fails(d):
    out=set()
    for f in glob.glob(d+'/part_*.xml'):
        r=ET.parse(f).getroot()
        for ts in r.iter('testsuite'):
            for tc in ts.iter('testcase'):
                if tc.find('failure') is not None:
                    out.add((ts.get('name'),tc.get('name')))
    return out
a=fails(sys.argv[1]); b=fails(sys.argv[2])
print('only in', sys.argv[1]); [print(' ',x) for x in sorted(a-b)]
print('only in', sys.argv[2]); [print(' ',x) for x in sorted(b-a)]
print('both'); [print(' ',x) for x in sorted(a&b)]
