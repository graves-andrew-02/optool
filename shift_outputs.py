import os as os
import shutil
import sys
planck_files  = [f for f in os.listdir() if 'planck_cross_sections' in f.lower()]
general_files = [f for f in os.listdir() if 'general_cross_sections' in f.lower()]

if len(planck_files) == 0:
  print('no planck files found')
  sys.exit(0)

if os.path.exists('Outputs') == False:
  os.mkdir('Outputs')
else:
  old_planck_files  = [f for f in os.listdir('Outputs/') if 'planck_cross_sections' in f.lower()]
  old_general_files = [f for f in os.listdir('Outputs/') if 'general_cross_sections' in f.lower()]
  if len(old_planck_files)>0 or len(old_general_files)>0:
    print('old files found, delete and replace? Y/N')
    response = input()
    if response == 'Y':
      for f in old_planck_files:
        os.remove('Outputs/' + f)
      for f in old_general_files:
        os.remove('Outputs/' + f)
      print('Contents Replaced')

    if response == 'N':
      print('Old contents retained, new files left in previous directory. Quitting')
      sys.exit(1)


for file in planck_files:
  shutil.move(file, 'Outputs/' + file)

for file in general_files:
  shutil.move(file, 'Outputs/' + file)