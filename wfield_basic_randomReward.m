root_folder = mfilename('fullpath');
if contains(root_folder,'LiveEditorEvaluationHelper')
    root_folder = matlab.desktop.editor.getActiveFilename;
end
disp(root_folder);
addpath(genpath(fileparts(root_folder)))
%
computer = 'bkrunch2';
%
if strcmp(computer, 'bkrunch2')
    path_to_dataframe = uigetdir('E:\data\analysis\');
else
    path_to_dataframe = uigetdir('J:\data\analysis\');
end
% dataframe prepared with a python script
opts = load(fullfile(path_to_dataframe, '\behaviour_imaging_synched.mat'));
temp = split(path_to_dataframe, '\');
opts.analysis_folder = join([temp{1} '\' temp{2} '\' temp{3} '\']);
opts.session = [temp{end}];
clear temp
opts.N_TRIALS = length(opts.stimulus);
opts.trials = cell(1, opts.N_TRIALS);
opts.imgSize = [512,512];
opts = getPreStim(opts);
opts = getStimDuration(opts);
opts = getActiveTrials(opts, 20); % window_size = 20
opts.fps = double(opts.fps);
opts.stimStartFrame = round(opts.preStim*opts.fps);
if any(strcmp(opts.stimulus, 'visual') & strcmp(opts.outcome, 'H'))  opts.context = 'visual'; else opts.context = 'tactile'; end
for k = 1:opts.N_TRIALS
    opts.trials{k} = ['Trial_' int2str(k) '.mat'];
end
try
    a = load(fullfile(path_to_dataframe, '\registered_map.mat'));
    opts.registered = a.registered;
    opts.region_acronyms = a.region_acronyms;
    clear a
    outline = opts.registered;
    outline(find(opts.registered)) = 1;
    opts.outline = outline;
    clear outline
    outline_map = round(diff(opts.registered),1);
    outline_map2 = outline_map;
    inds = find(outline_map);
    inds_zero = find(outline_map == 0);
    outline_map2(inds) = 0;
    outline_map2(inds_zero) = 1;
    outline_map2(512,512) = 1;
    opts.outline_map = outline_map2;
    clear inds inds_zero outline_map outline_map2
catch
    warning('Registered map is missing');
end
%%
% this takes a while - case we want to calculate some stats on the trial data - here is percentile
% tic
% p1 = calculatePercentile(opts, 1);
% toc
% load data from behavioral experiment
tic
baseline_range = [-1.6 -0.6];
disp('Loading and dff')
vs_not = loadTrials(opts, 'visual_and_somatosensory','NOT');
vs_not_dFF = calculateDFF(vs_not, baseline_range, opts, false);
vs_not_dFF = squeeze(nanmean(vs_not_dFF, 1));
clear vs_not
vs_ar = loadTrials(opts, 'visual_and_somatosensory','AR');
vs_ar_dFF = calculateDFF(vs_ar, baseline_range, opts, false);
vs_ar_dFF = squeeze(nanmean(vs_ar_dFF, 1));
clear vs_ar
toc

tic
disp('visual')
v_not = loadTrials(opts, 'visual','NOT');
v_not_dFF = calculateDFF(v_not, baseline_range, opts, false);
v_not_dFF = squeeze(nanmean(v_not_dFF, 1));
clear v_not
v_ar = loadTrials(opts, 'visual','AR');
v_ar_dFF = calculateDFF(v_ar, baseline_range, opts, false);
v_ar_dFF = squeeze(nanmean(v_ar_dFF, 1));
clear v_ar
toc

tic
disp('tactile')
s_not = loadTrials(opts, 'somatosensory','NOT');
s_not_dFF = calculateDFF(s_not, baseline_range, opts, false);
s_not_dFF = squeeze(nanmean(s_not_dFF, 1));
clear s_not
s_ar = loadTrials(opts, 'somatosensory','AR');
s_ar_dFF = calculateDFF(s_ar, baseline_range, opts, false);
s_ar_dFF = squeeze(nanmean(s_ar_dFF, 1));
clear vs_ar
toc

tic
disp('none')
n_not = loadTrials(opts, 'none','NOT');
n_not_dFF = calculateDFF(n_not, baseline_range, opts, false);
n_not_dFF = squeeze(nanmean(n_not_dFF, 1));
clear n_not
n_ar = loadTrials(opts, 'none','AR');
n_ar_dFF = calculateDFF(n_ar, baseline_range, opts, false);
n_ar_dFF = squeeze(nanmean(n_ar_dFF, 1));
clear n_ar
toc

%%
disp('Plotting montage figure')
crop = false; 

savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage');
numRows = 8;
range = [-0.2 0.6];
step = 0.1;


imagesToDisplay = montageCustom2(opts, vs_ar_dFF, range, step);
if crop
    a = squeeze(mean(imagesToDisplay,3));
    b = (a)./(max(a));
    figure;
    [~, rectout] = imcrop(b);
    sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
    sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
    sizeZ = size(imagesToDisplay, 3);
    vs_ar_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        vs_ar_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
end

figure('Name', 'Montage per condition');
tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
% clims = [-0.05 0.05];
map = colormap_BlueWhiteRed();
% map = parula();
nexttile;
if crop
    montage(vs_ar_list, 'Size', [1, size(vs__ar_list,3)]);
    clims = [-prctile(imagesCropped(:), 98) prctile(imagesCropped(:),98)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: Visual + Tactile, Autorewarded')

nexttile
imagesToDisplay = montageCustom2(opts, vs_not_dFF, range, step);
if crop
    vs_not_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        vs_not_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(vs_not_list, 'Size', [1, size(vs_not_list,3)]);
    clims = [-prctile(imagesCropped(:), 98) prctile(imagesCropped(:),98)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca; 
ax.CLim = clims;
colorbar
title('Stimulus: Visual + Tactile') 

nexttile
imagesToDisplay = montageCustom2(opts, v_ar_dFF, range, step);
if crop
    v_ar_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        v_ar_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(v_ar_list, 'Size', [1, size(v_ar_list,3)]);
    clims = [-prctile(imagesCropped(:), 98) prctile(imagesCropped(:),98)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca; 
ax.CLim = clims;
colorbar
title('Stimulus: Visual, Autorewarded')

nexttile
imagesToDisplay = montageCustom2(opts, v_not_dFF, range, step);
if crop
    v_not_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        v_not_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(v_not_list, 'Size', [1, size(v_not_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca; 
ax.CLim = clims;
colorbar
title('Stimulus: Visual')

nexttile
imagesToDisplay = montageCustom2(opts, s_ar_dFF, range, step);
if crop
    s_ar_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        s_ar_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(s_ar_list, 'Size', [1, size(s_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end

colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: Tactile, Autorewarded')

nexttile
imagesToDisplay = montageCustom2(opts, s_not_dFF, range, step);
if crop
    s_not_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        s_not_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(s_not_list, 'Size', [1, size(s_not_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end

colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: Tactile')

nexttile
imagesToDisplay = montageCustom2(opts, n_ar_dFF, range, step);
if crop
    none_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        none_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(none_list, 'Size', [1, size(none_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: None, Autorewarded')

nexttile
imagesToDisplay = montageCustom2(opts, n_not_dFF, range, step);
if crop
    none_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        none_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(none_list, 'Size', [1, size(none_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: None')


%%
disp('Plotting montage figure')
crop = false; 

savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage');
numRows = 8;
range = [-0.2 0.6];
step = 0.1;

vs_dFF = (vs_ar_dFF + vs_not_dFF(1:size(vs_ar_dFF, 1), :, :))./2;
imagesToDisplay = montageCustom2(opts, vs_dFF, range, step);
if crop
    a = squeeze(mean(imagesToDisplay,3));
    b = (a)./(max(a));
    figure;
    [~, rectout] = imcrop(b);
    sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
    sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
    sizeZ = size(imagesToDisplay, 3);
    vs_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        vs_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
end

figure('Name', 'Montage per condition');
tiledLayout = tiledlayout(4, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
% clims = [-0.05 0.05];
map = colormap_BlueWhiteRed();
% map = parula();
nexttile;
if crop
    montage(vs_list, 'Size', [1, size(vs_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: Visual + Tactile')


nexttile
v_dFF = (v_ar_dFF + v_not_dFF(1:size(v_ar_dFF, 1), :, :))./2;
imagesToDisplay = montageCustom2(opts, v_dFF, range, step);
if crop
    v_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        v_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(v_list, 'Size', [1, size(v_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca; 
ax.CLim = clims;
colorbar
title('Stimulus: Visual') 

nexttile
s_dFF = (s_ar_dFF + s_not_dFF(1:size(s_ar_dFF, 1), :, :))./2;
imagesToDisplay = montageCustom2(opts, s_dFF, range, step);
if crop
    s_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        s_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(s_list, 'Size', [1, size(s_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end

colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: Tactile')

nexttile
n_dFF = (n_ar_dFF + n_not_dFF(1:size(n_ar_dFF, 1), :, :))./2;
imagesToDisplay = montageCustom2(opts, n_dFF, range, step);
if crop
    none_list = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        none_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(none_list, 'Size', [1, size(none_list,3)]);
%     clims = [prctile(imagesCropped(:), 1) prctile(imagesCropped(:),99)];
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
    clims = [-prctile(imagesToDisplay(:), 98) prctile(imagesToDisplay(:),98)];
end
colormap(map)
ax = gca;
ax.CLim = clims;
colorbar
title('Stimulus: None')
