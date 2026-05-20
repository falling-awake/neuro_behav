import numpy as np
import matplotlib.pyplot as plt
import tifffile
import glob
import os

analysis_folder = 'E:/data/analysis/'
foldername = 'E:/data/1photon/raw/230407_MG017__no_cam_MG/'
analysis_results = analysis_folder+foldername.split('/')[-2]
os.chdir(foldername)
# check out if there are folders inside
inside = glob.glob('*')
sessions = [s for s in inside if os.path.isdir(s)]
tif_files = list()
if len(inside):
    for session in sessions:
        folder = foldername+session
        tif_files.append([f for f in os.listdir(folder) if os.path.isfile(os.path.join(folder, f)) and '.tif' in f])

# Load the sample image
tif = tif_files[0][10]
tif_image = tifffile.imread(foldername+sessions[0]+'/'+tif)
tif_image = tif_image[0, :, :]
# Create a figure and axes to display the image
fig, ax = plt.subplots()

# Display the image
ax.imshow(tif_image, cmap='gray')

# Instructions for the user
print("Please draw the first rectangle by clicking and dragging the mouse on the image. \nPress 'Enter' when done.")
plt.show(block=False)

# Wait for the user to draw the first rectangle
rect1 = plt.ginput(2)
rect1 = np.array(rect1)

# Draw the first rectangle on the image
rect1_patch = plt.Rectangle(rect1[0], rect1[1][0] - rect1[0][0], rect1[1][1] - rect1[0][1],
                             linewidth=2, edgecolor='r', facecolor='none')
ax.add_patch(rect1_patch)

# Prompt the user to agree with the result
plt.show(block=False)
agreement = input("Are you satisfied with the first rectangle? (y/n) ")

if agreement.lower() == 'n':
    # Remove the first rectangle from the image
    rect1_patch.remove()

    # Instructions for the user to draw the first rectangle again
    print("Please draw the first rectangle again by clicking and dragging the mouse on the image. \nPress 'Enter' when done.")
    plt.show(block=False)

    # Wait for the user to draw the first rectangle again
    rect1 = plt.ginput(2)
    rect1 = np.array(rect1)

    # Draw the first rectangle on the image again
    rect1_patch = plt.Rectangle(rect1[0], rect1[1][0] - rect1[0][0], rect1[1][1] - rect1[0][1],
                                 linewidth=2, edgecolor='r', facecolor='none')
    ax.add_patch(rect1_patch)

# Save the coordinates of the first rectangle
rect1_coords = [list(rect1[0]), list(rect1[1])]

# Prompt the user to draw the second rectangle
print("Please draw the second rectangle by clicking and dragging the mouse on the image. \nPress 'Enter' when done.")
plt.show(block=False)

# Wait for the user to draw the second rectangle
rect2 = plt.ginput(2)
rect2 = np.array(rect2)

# Draw the second rectangle on the image
rect2_patch = plt.Rectangle(rect2[0], rect2[1][0] - rect2[0][0], rect2[1][1] - rect2[0][1],
                             linewidth=2, edgecolor='b', facecolor='none')
ax.add_patch(rect2_patch)

# Prompt the user to agree with the result
plt.show(block=False)
agreement = input("Are you satisfied with the second rectangle? (y/n) ")

if agreement.lower() == 'n':
    # Remove the second rectangle from the image
    rect2_patch.remove()

    # Instructions for the user to draw the second rectangle again
    print("Please draw the second rectangle again by clicking and dragging the mouse on the image. \nPress 'Enter' when done.")
    plt.show(block=False)

    # Wait for the user to draw the second rectangle again
    rect2 = plt.ginput(2)
    rect2 = np.array(rect2)

    # Draw the second rectangle on the image again
    rect2_patch = plt.Rectangle(rect2[0], rect2[1][0] - rect2[0][0], rect2[1][1] - rect2[0][1],
                                 linewidth=2, edgecolor='b', facecolor='none')
    ax.add_patch(rect2_patch)

# Save the coordinates of the second rectangle
rect2_coords = [list(rect2[0]), list(rect2[1])]

# Display the instructions for the user after drawing the rectangles
print("Thank you for drawing the rectangles. Here is the result:")

# Draw both rectangles on the image
ax.add_patch(rect1_patch)
ax.add_patch(rect2_patch)

# Display the final image with both rectangles
plt.show()

# Save the agreed coordinates of the rectangles
V1_coords = rect1_coords
S1_coords = rect2_coords

V1_x1, V1_x2 = round(V1_coords[0][0]), round(V1_coords[1][0])
V1_y2, V1_y1 = round(V1_coords[0][1]), round(V1_coords[1][1])
S1_x1, S1_x2 = round(S1_coords[0][0]), round(S1_coords[1][0])
S1_y2, S1_y1 = round(S1_coords[0][1]), round(S1_coords[1][1])
# Create a mask with True values for the pixels within the rectangles
# mask1 = np.zeros_like(stack[0], dtype=bool)
# mask1[y1:y2, x1:x2] = True
os.chdir(analysis_results)
with open('data.txt', 'w') as file:
    file.write(f'V1_x1 = {V1_x1}\n')
    file.write(f'V1_x2 = {V1_x2}\n')
    file.write(f'V1_y1 = {V1_y1}\n')
    file.write(f'V1_y2 = {V1_y2}\n')
    file.write(f'S1_x1 = {S1_x1}\n')
    file.write(f'S1_x2 = {S1_x2}\n')
    file.write(f'S1_y1 = {S1_y1}\n')
    file.write(f'S1_y2 = {S1_y2}\n')
# dff_files = [f for f in os.listdir(analysis_results) if ('dff_V1.npy' in f or 'dff_S1.npy' in f)]
dff_files = [f for f in os.listdir(analysis_results) if 'dff.npy' in f]
sem_files = [f for f in os.listdir(analysis_results) if 'sem.npy' in f]
std_files = [f for f in os.listdir(analysis_results) if 'std.npy' in f]
behaviour = np.load('behaviour_imaging_synched.pkl', allow_pickle = True)
behaviour = behaviour.loc[(behaviour.engaged == 1)&(behaviour.imaged==1)]
combos = list(set(list(zip(behaviour.stimulus, behaviour.outcome))))
combos = sorted(combos, key = lambda x: x[0])
fig_V1, ax_V1 = plt.subplots(nrows=2, ncols=4, figsize = [16,9])
for i, ax_i in enumerate(ax_V1.flat):
    combination = combos[i]
    data = behaviour.loc[(behaviour.stimulus==combination[0])&(behaviour.outcome==combination[1])]
    if len(data) == 0:
        continue
    data.reset_index(drop = True, inplace = True)
    avg_stim_frame = round(np.mean([np.where(data.loc[j].stack_idx == data.loc[j].photo_frame_idx)[0][0] for j in range(len(data))]))
    fps = round(1/round(2/avg_stim_frame,2))
    # dff = np.load(combination[0]+'_'+combination[1]+'_dff.npy')
    dff_V1 = np.load(combination[0]+'_'+combination[1]+'_dff_V1.npy')
    # dff_V1= dff[avg_stim_frame-round(fps):avg_stim_frame+round(fps), V1_y1:V1_y2, V1_x1:V1_x2]
    if len(data) == 1:
        dff_V1 = dff_V1[0]
        dff_V1 = dff_V1[avg_stim_frame-round(fps):avg_stim_frame+round(fps),:,:]
        ax_i.plot(np.arange(-1,1,round(2/avg_stim_frame,2)), dff_V1.mean(axis = (1,2)))
    else:
        std_V1 = np.std(dff_V1, axis = 0)
        sem_V1 = std_V1/np.sqrt(len(data))
        dff_V1 = np.mean(dff_V1, axis = 0)
        dff_V1 = dff_V1[avg_stim_frame-round(fps):avg_stim_frame+round(fps), :, :]
        sem_V1 = sem_V1[avg_stim_frame-round(fps):avg_stim_frame+round(fps), :, :]
        # std = np.load(combination[0]+'_'+combination[1]+'_std.npy')
        # sem = np.load(combination[0]+'_'+combination[1]+'_sem.npy')
        # sem_V1= sem[avg_stim_frame-round(fps):avg_stim_frame+round(fps), V1_y1:V1_y2, V1_x1:V1_x2]
        ax_i.errorbar(np.arange(-1,1,round(2/avg_stim_frame,2)), dff_V1.mean(axis = (1,2)), sem_V1.mean(axis = (1,2)))

    ax_i.set_title('{}-{}'.format(combination[0], combination[1]))


fig_S1, ax_S1 = plt.subplots(nrows=2, ncols=4, figsize = [16,9])
for i, ax_i in enumerate(ax_S1.flat):
    combination = combos[i]
    data = behaviour.loc[(behaviour.stimulus==combination[0])&(behaviour.outcome==combination[1])]
    if len(data) == 0:
        continue
    data.reset_index(drop = True, inplace = True)
    avg_stim_frame = round(np.mean([np.where(data.loc[j].stack_idx == data.loc[j].photo_frame_idx)[0][0] for j in range(len(data))]))
    fps = round(1/round(2/avg_stim_frame,2))
    # dff = np.load(combination[0]+'_'+combination[1]+'_dff.npy')
    dff_S1 = np.load(combination[0]+'_'+combination[1]+'_dff_S1.npy')
    # dff_S1= dff[avg_stim_frame-round(fps):avg_stim_frame+round(fps), S1_y1:S1_y2, S1_x1:S1_x2]
    if len(data) == 1:
        dff_S1 = dff_S1[0]
        dff_S1 = dff_S1[avg_stim_frame-round(fps):avg_stim_frame+round(fps),:,:]
        ax_i.plot(np.arange(-1,1,round(2/avg_stim_frame,2)), dff_S1.mean(axis = (1,2)))
    else:
        # sem = np.load(combination[0]+'_'+combination[1]+'_sem.npy')
        # std = np.load(combination[0]+'_'+combination[1]+'_dff.npy')
        # std_S1 = std[avg_stim_frame-round(fps):avg_stim_frame+round(fps), S1_y1:S1_y2, S1_x1:S1_x2]
        # sem_S1 = sem[avg_stim_frame-round(fps):avg_stim_frame+round(fps), S1_y1:S1_y2, S1_x1:S1_x2]
        std_S1 = np.std(dff_S1, axis = 0)
        sem_S1 = std_S1/np.sqrt(len(data))
        dff_S1 = np.mean(dff_S1, axis = 0)
        dff_S1 = dff_S1[avg_stim_frame-round(fps):avg_stim_frame+round(fps), :, :]
        sem_S1 = sem_S1[avg_stim_frame-round(fps):avg_stim_frame+round(fps), :, :]
        ax_i.errorbar(np.arange(-1,1,round(2/avg_stim_frame,2)), dff_S1.mean(axis = (1,2)), sem_S1.mean(axis = (1,2)))
    ax_i.set_title('{}-{}'.format(combination[0], combination[1])) 
# for combination in combos: load dff and sem, plot error bar
print('debug')

min_y, max_y = list(), list()
for i, ax_i in enumerate(ax_V1.flat):
    limy = ax_i.get_ylim()
    min_y.append(limy[0])
    max_y.append(limy[1])

min_y = np.min(min_y)
max_y = np.max(max_y)

for i, ax_i in enumerate(ax_V1.flat):
    ax_i.set_ylim((min_y, max_y))

min_y, max_y = list(), list()
for i, ax_i in enumerate(ax_S1.flat):
    limy = ax_i.get_ylim()
    min_y.append(limy[0])
    max_y.append(limy[1])

min_y = np.min(min_y)
max_y = np.max(max_y)

for i, ax_i in enumerate(ax_S1.flat):
    ax_i.set_ylim((min_y, max_y))

print('debug')
