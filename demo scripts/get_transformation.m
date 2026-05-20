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
atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'));
maskall = atlas.maskall;
region_acronyms = atlas.region_acronyms;
session_name = '240830_MG041__no_cam_MG';
analysis_folder = 'E:\data\analysis_MG';
both_hemispheres = true;
%%
fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat');
atlas = load(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'));
opts.registered = atlas.registered;
opts.region_acronyms = atlas.region_acronyms;
outline = opts.registered;
outline(find(opts.registered)) = 1;
opts.outline = outline;
opts.rectout = cropByBrainMask(opts.outline);
if both_hemispheres
    disp('Loading atlas both hemispheres');
    atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'));
else
    disp('Loading atlas left hemisphere');
    atlas = load(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_lh_resmatch.mat'));
end
reference = atlas.maskall;
% registration warning turned into an error
s = warning('error', 'images:imregcorr:weakPeakCorrelation');
reference(reference==1) = 0;
reference(reference<2) = 0;
tmp = opts.registered;
tmp(tmp==1) = 0;
tmp(tmp<2) = 0;
tmp = rot90(tmp, -1);
t_form = imregcorr(tmp, reference);
atlasRegistered = imwarp(tmp,t_form, 'OutputView', imref2d(size(reference)));
opts.registered = tmp;
rot_90_right = true;
opts.atlasRegistered = atlasRegistered;
outline = atlasRegistered;
outline(find(atlasRegistered)) = 1;
opts.outline = outline;
opts.rectout = cropByBrainMask(opts.outline);
outline_map = round(diff(opts.atlasRegistered),1);
outline_map2 = outline_map;
inds = find(outline_map);
inds_zero = find(outline_map == 0);
outline_map2(inds) = 0;
outline_map2(inds_zero) = 1;
outline_map2(:,end) = 1;
opts.outline_map = outline_map2;
%%
masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
BW = masks.BW;
if rot_90_right
    BW = rot90(BW, -1);
end
% if BW is in original dimensions, crop
if size(BW,1) == size(BW,2)
    if ~isfield(opts, 'rectout')
        opts.rectout = cropByBrainMask(opts.outline);
    end
    BW = imwarp(BW,t_form, 'OutputView', imref2d(size(reference)));
    BW_cropped = imcrop(BW, opts.rectout);

    maskall = imwarp(maskall,t_form, 'OutputView', imref2d(size(reference)));
    maskall_cropped = imcrop(maskall, opts.rectout);
    maskall_cropped_int = int8(maskall_cropped);

elseif size(BW,1) == image_height +1
    BW(1,:) = [];
end
%%
atlasRegistered_cropped = imcrop(opts.atlasRegistered, opts.rectout);
%%
dff_file = matfile(fullfile(analysis_folder, session_name, [session_name '.mat']));
image_dff = reshape(dff_file.dFF(:, 100), dff_file.image_height, dff_file.image_width);
outline_map_cropped = imcrop(opts.outline_map, opts.rectout);
figure
imagesc(image_dff.*outline_map_cropped)
colorbar
clim([-0.3 0.3])
daspect([1 1 1])


figure
plotAtlasAligned(image_dff, (maskall_cropped./66))
clim([-0.3 0.3])

%% save t_form, atlasRegistered + cropped, outline_map + cropped, BW + cropped
save_path = fullfile(analysis_folder, session_name, 'transfromation.mat');

rectout = opts.rectout;
save(save_path, 't_form', 'BW', 'BW_cropped', 'outline_map', 'outline_map_cropped', 'maskall_cropped','maskall_cropped_int');
