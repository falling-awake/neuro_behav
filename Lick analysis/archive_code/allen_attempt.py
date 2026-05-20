import pandas as pd
from allensdk.core.mouse_connectivity_cache import MouseConnectivityCache
import matplotlib.pyplot as plt
import numpy as np

# Initialize the MouseConnectivityCache
mcc = MouseConnectivityCache()
selection_dorsal_cortex = [
    'MOB',
    'FRP',
    'MOp',
    'MOs',
    'SSp-n',
    'SSp-m',
    'SSp-un',
    'PL',
    'ACAd',
    'RSPv',
    'RSPd',
    'RSPagl',
    'VISC',
    'SSs',
    'SSp-bfd',
    'SSp-tr',
    'SSp-ll',
    'SSp-ul',
    'TEa',    
    'AUDd',
    'AUDp',
    'AUDpo',
    'AUDv',
    'VISli',
    'VISpor',
    'VISpl',
    'VISpm',
    'VISl',
    'VISal',
    'VISrl',
    'VISa',
    'VISam',
    'VISp']

# Get the adult mouse structure tree
structure_tree = mcc.get_structure_tree()

# Get the cortical regions
cortical_regions = structure_tree.get_structures_by_acronym(selection_dorsal_cortex)

# Create an empty dataframe to store the region data
region_data = pd.DataFrame(columns=['Region', 'Hemisphere', 'Center', 'Boundaries'])

# Iterate through the cortical regions
fig, ax = plt.subplots(figsize = [16,9])
for region in cortical_regions:
    # Get the region's name
    region_name = region['name']
    
    # Get the region's ID
    region_id = region['id']
    template, cm_info = mcc.get_structure_mask(region_id)
    h,d,w = np.shape(template)
    proj = np.zeros((h,w), dtype = np.int16)
    for i in range(h):
        for j in range(w):
            for z in range(d): 
                if template[i,z,j] > 0:
                    proj[i,j] = template[i,z,j]
                    break
    ax.imshow(proj)
    print(proj.shape)
    print('Region {} done'.format(region_name))
    # Get the region's center of mass coordinates
    # center_of_mass = mcc.get_structure_unionizes(experiment_ids=[], structure_ids=[region_id], is_injection=False, hemisphere_ids=3)
    
    # Filter the coordinates at 10 microns depth from the top
#     depth = 10000  # 10 microns in micrometers
#     center_of_mass_depth = center_of_mass[center_of_mass[:, 2] <= depth]
    
#     # Get the left hemisphere coordinates
#     left_coordinates = center_of_mass_depth[center_of_mass_depth[:, 0] < 0]
    
#     # Get the right hemisphere coordinates
#     right_coordinates = center_of_mass_depth[center_of_mass_depth[:, 0] > 0]
    
#     # Get the region's bounding box coordinates
#     region_bounding_box = structure_tree.get_bounds(region_id)
    
#     # Format the coordinates as strings
#     center_str = ", ".join(f"({x}, {y}, {z})" for x, y, z in center_of_mass_depth)
#     boundaries_str = f"({region_bounding_box[0]}, {region_bounding_box[1]}, {region_bounding_box[2]}) - ({region_bounding_box[3]}, {region_bounding_box[4]}, {region_bounding_box[5]})"
    
#     # Add the region data to the dataframe
#     for coord in left_coordinates:
#         region_data = region_data.append({'Region': region_name, 'Hemisphere': 'Left', 'Center': coord, 'Boundaries': boundaries_str}, ignore_index=True)
#     for coord in right_coordinates:
#         region_data = region_data.append({'Region': region_name, 'Hemisphere': 'Right', 'Center': coord, 'Boundaries': boundaries_str}, ignore_index=True)

# # Print the resulting dataframe
# print(region_data)