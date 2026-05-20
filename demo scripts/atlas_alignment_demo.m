current_folder = mfilename('fullpath');
if contains(current_folder,'LiveEditorEvaluationHelper')
    current_folder = matlab.desktop.editor.getActiveFilename;
end
disp(current_folder);
current_folder = fileparts(current_folder);
cd(current_folder)
disp(current_folder);
root_folder = fileparts(current_folder);
addpath(genpath(root_folder));
% load resolution - matched atlas
% atlas = load(fullfile(root_folder, 'utils',
% 'dorsal_cortex_wfield_4x_lh_resmatch.mat')); % wide-filed rig, 4x
% objective
% atlas = load(fullfile(root_folder, 'utils','dorsal_cortex_wfield_lh_resmatch.mat')); % wide-field rig, 2x objective,
% two hemispheres
atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'));
maskall = atlas.maskall;
region_acronyms = atlas.region_acronyms;
%% load aligned skull image from retino experiment
% retino_image = imread(fullfile(root_folder, 'demo data', 'Retinotopy', '221129_MG014', 'skull_Asli.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '231204_MG024_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '231204_MG022_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '231218_MG022_rig4_2x', 'skull.png'));
retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '231205_MG025_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_YA021_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_YA023_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_YA024_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_MG026_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_MP003_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_MG030_rig4_2x', 'skull.png'));

% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240626_MG033_rig4_2x', 'skull_v2.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240626_MG034_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240626_MG035_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240811_MG042_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240811_MG041_rig4_2x', 'skull.png'));

% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240811_MG037_rig4_2x', 'skull_v2.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_MP003_rig4_2x', 'skull.png'));
% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240320_MG030_rig4_2x', 'skull_v2.png'));

% retino_image = imread(fullfile(fileparts(root_folder), 'Retinotopy results complete', '240527_MG036_rig4_2x', 'skull.png'));

figure;
[~, rectout] = imcrop(retino_image);
retino_image = retino_image(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
% retino_image = retino_image(134:421, 167:458); % you can pre-crop your image, then you can skip this
figure('Name', 'Skull image aligned')
% retino_image = (retino_image-min(retino_image(:)))./(max(retino_image(:))-min(retino_image(:)));
imagesc(retino_image)
axis off
daspect([1 1 1]);
colormap gray
impixelinfo

%% Reference image from the session
% Select folder with your tif recordings. This scrip will treat as
% reference image the average frame of the firt tif in the session. 
% recording_folder = fullfile(root_folder, 'demo data', 'Raw', '230202_MG014__no_cam_MG', 'run00_173751_06_allStim_visual');
% recording_folder = uigetdir('E:\data\1photon\raw\'); % select recording folder (where your tifs are)
recording_folder  = uigetdir('//10.86.0.69/nerfceph/boninlabwip2024/data/1photon/raw');
cd(recording_folder);
tif_files = dir(fullfile(recording_folder, '*.tif'));
reference = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
reference = nanmean(reference, 3);
reference = rot90(reference, -1); % I need to rotate my images, this does 90 degrees clockwises
% clims = [prctile(reference(:), 2) prctile(reference(:), 98)];
cd(current_folder)
figure('Name', 'Reference image');
imagesc(reference);
% clim(clims)
axis off
colormap gray
daspect([1 1 1])
%% select points
% reference_cp=(reference-mean(reference(:)))./(max(reference(:)));
reference_cp=(reference_adj-min(reference_adj(:)))./(max(reference_adj(:))-min(reference_adj(:)));
reference_cp=uint8(reference_cp.*255);
map_cp= maskall./max(maskall(:));
map_cp=uint8(map_cp.*255);
[moving_points, fixed_points]= cpselect(map_cp, reference_cp, 'Wait', true);
%% registration
t_form=fitgeotrans(moving_points,fixed_points,'nonreflectivesimilarity');
registered = imwarp(maskall,t_form, 'OutputView', imref2d(size(reference)));
figure('Name', 'Overlay')
plotAtlasAligned(reference, registered)
%% save
% analysis_session = fullfile(root_folder, 'demo data', 'Analysis', '230202_MG014__no_cam_MG');
session_name = split(fileparts(recording_folder), '\');
session_name = session_name{end};
analysis_session = fullfile(fileparts(fileparts(fileparts(root_folder))), 'analysis_MG', session_name);
cd(analysis_session)
registered = rot90(registered); % need to ratate my map back
% save(fullfile(analysis_session, 'registered_map.mat'), 'registered', 'region_acronyms');
save(fullfile(analysis_session, 'registered_map_bothHS.mat'), 'registered', 'region_acronyms');
% outline = diff(round(registered, 4));
% outline(outline~=0) = 1;
%% load alignment data from json
% alignment = readJson('E:\data\user\Mihaela\widefield_mihaela\Registration Virginie\LV002\alignment.json');
% registered = getTransformationFromJson(alignment, maskall, reference);
% figure('Name', 'Overlay')
% fig = clf();
% ax1 = axes(fig);
% ax2 = copyobj(ax1, fig);
% imagesc(ax1, reference)
% colormap(ax1, 'gray')
% imagesc(ax2, registered, 'AlphaData', 0.2)
% colormap(ax2, 'prism')
% ax2.UserData = linkprop([ax1,ax2], {'Position', 'InnerPosition', 'DataAspectRatio', 'xtick', 'ytick', 'ydir', 'xdir', 'xlim', 'ylim'});
% ax2.Visible = 'off';
% daspect([1 1 1])
reference_cp = (reference-min(reference(:)))./(max(reference(:))-min(reference(:)));
reference_cp = rot90(reference_cp);
outline = registered;
outline(find(registered)) = 1;
outline_map = round(diff(registered),1);
outline_map2 = outline_map;
inds = find(outline_map);
inds_zero = find(outline_map == 0);
outline_map2(inds) = 0;
outline_map2(inds_zero) = 1;
outline_map2(end+1,:) = 1;
outline_map = outline_map2;
rectout = cropByBrainMask(outline);
%%
figure
imagesc(reference_cp)
daspect([1 1 1])
colormap("gray")
impixelinfo
[~, rectout_background] = imcrop;
%%
figure;
imagesc(reference_cp);
daspect([1 1 1]);

colormap("gray")
BW = roipoly;
save(fullfile(analysis_session, 'masks.mat'), 'BW', 'rectout_background');

