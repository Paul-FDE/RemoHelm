#!/usr/bin/env python3
"""在仅装 Command Line Tools 的 Mac 上执行无参数同步测试。"""
import os
import platform
import re
import subprocess
import tempfile
from pathlib import Path
root = Path(__file__).resolve().parents[1]
os.chdir(root)
scratch = Path(os.environ.get('HELM_BUILD_DIR', str(Path.home()/'Library/Caches/RemoHelmBuild')))
args = ['swift','build','--scratch-path',str(scratch),'-j','5']
subprocess.run(args,check=True)
binary = Path(subprocess.check_output(args+['--show-bin-path'],text=True).strip())
with tempfile.TemporaryDirectory() as tmp:
    files, calls = [], []
    for f in sorted((root/'Tests/RemoteMicTests').glob('*.swift')):
        code = f.read_text()
        for match in re.finditer(r'^struct (\w+Tests) \{|^\s*@Test func (\w+)\(\) \{',code,re.M):
            if match[1]:
                suite = match[1]
            else:
                calls.append(suite+'().'+match[2]+'()')
        code = re.sub(r'^@Suite\(.*\)\s*$', '',code,flags=re.M)
        code = code.replace('import Testing','import Foundation').replace('@Test func ','func ').replace('#expect(','expect(')
        out = Path(tmp)/f.name
        out.write_text(code)
        files.append(str(out))
    assert len(calls)>=45
    runner=Path(tmp)/'main.swift'
    runner.write_text('var checks=0\nfunc expect(_ value:Bool,file:StaticString=#fileID,line:UInt=#line){precondition(value,"check failed",file:file,line:line);checks+=1}\n'
                      +'\n'.join(calls)+'\nprint("Passed '+str(len(calls))+' tests, \\(checks) checks")\n')
    files.append(str(runner))
    for name in ('RemoteMic','AudioExceptionGuard'):
        files.extend(str(obj) for obj in (binary/(name+'.build')).glob('*.o'))
    subprocess.run(['swiftc','-target',platform.machine()+'-apple-macosx14.0','-I',str(binary/'Modules'),
                    '-Xcc','-fmodule-map-file='+str(binary/'AudioExceptionGuard.build/module.modulemap'),
                    *files,'-o',tmp+'/check'],check=True)
    subprocess.run([tmp+'/check'],check=True)
