import json
import wfield
import tifffile

# to try out 
bkrunch = '//bkrunch/50t/data/'
json_file = bkrunch + 'user/Mihaela/Retinotopy results complete/230203_MG014_rig4_2x/Retino.json'
average_tiff = bkrunch + 'user/Mihaela/Retinotopy results complete/230203_MG014_rig4_2x/avg_01_checkerboard_subtractmin_rotate90.tif'

refs = open(json_file)
refs = json.load(refs)

average = tifffile.imread(average_tiff)
print('debug point')
