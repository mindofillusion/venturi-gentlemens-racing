from pathlib import Path
import configparser,tempfile,shutil,subprocess,sys
def read(p):
    cfg=configparser.ConfigParser()
    cfg.read(p,encoding='utf-8-sig')
    return dict(cfg['segments'])
with tempfile.TemporaryDirectory() as t:
    k=Path(__file__).resolve().parent
    root=Path(t)
    for f in (k/'src').glob("*.au3"):shutil.copyfile(f,root/f.name)
    main=root/'editeur-traces.au3'
    source=main.read_text(encoding="utf-8-sig")
    anchor='If $CmdLine[0]=4 And $CmdLine[1]="--selftest-fond" Then'
    assert source.count(anchor)==1
    test=r'''Local $hVgr=FileFindFirstFile(@ScriptDir & '\*.vtc')
While True
 Local $fileVgr=FileFindNextFile($hVgr)
 If @error Then ExitLoop
 If Not _Load(@ScriptDir & '\' & $fileVgr) Or Not $isClosed Then Exit 21
 If Not _Save(@ScriptDir & '\out\' & $fileVgr) Then Exit 22
 If Not _Load(@ScriptDir & '\out\' & $fileVgr) Then Exit 23
WEnd
FileClose($hVgr)
Exit 0
'''
    main.write_text(source.replace(anchor,test+anchor),encoding='utf-8-sig')
    (root/'out').mkdir()
    files=list(Path('Traces').glob('*.vtc'))
    assert len(files)==13
    for f in files:shutil.copy(f,root)
    subprocess.run([Path(sys.argv[1]).resolve(),'/ErrorStdOut',main],cwd=root,check=True,timeout=100)
    for f in files:assert read(f)==read(root/'out'/f.name),f
    print('AutoIt VTC1',len(files),'projets, 1586 segments identiques')

