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
%%
recording_folder = uigetdir('E:\data\1photon\raw\'); % select recording folder (where your tifs are)
cd(recording_folder);
tif_files = dir(fullfile(recording_folder, '*.tif'));
reference = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
reference = nanmean(reference, 3);
reference = rot90(reference, -1); % I need to rotate my images, this does 90 degrees clockwises
% clims = [prctile(reference(:), 2) prctile(reference(:), 98)];
cd(current_folder)
% figure('Name', 'Reference image');
% imagesc(reference);
% % clim(clims)
% axis off
% colormap gray
% daspect([1 1 1])
%
session_name = split(fileparts(recording_folder), '\');
session_name = session_name{end};
analysis_session = fullfile(fileparts(fileparts(fileparts(root_folder))), 'analysis_MG', session_name);
aligned = load(fullfile(analysis_session, 'registered_map_bothHS.mat'));
registered = aligned.registered;
figure;
plotAtlasAligned(rot90(reference, 1), registered);
