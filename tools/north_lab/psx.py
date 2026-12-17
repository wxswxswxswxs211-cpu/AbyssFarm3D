from pathlib import Path
import os,zipfile
os.chdir(Path(__file__).resolve().parent)
with zipfile.ZipFile(Path('F:/Chrome下载/FREEPSXUI (1).zip')) as z:
    print(z.read("README.txt").decode("utf8",errors="ignore")[:1260])
    Path("art/ui_LICENSE.txt").write_bytes(z.read("README.txt"))
    for i in range(1,10):
        tag='Skin%02d-'%i
        for tail in ['Cropped_Inventory','Cropped_Text-Block','Selection_Solo_Inventory','Pause-Menu','Selection_Solo_Pause-Menu','Save-Complete','Cropped_Question_Select-Item']:
            name=tag+tail+'.png'
            if 'trueres_240p/'+name in z.namelist():Path('art',name).write_bytes(z.read('trueres_240p/'+name))
