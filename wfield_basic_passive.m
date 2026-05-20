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

% tic
% baseline = [-opts.preStim 0];
% opts.baseline_dFF = [-1.8 -0.8];
% [mean_image, std_image] = getMeanSTD(opts, baseline);
% 
% opts.mean_image = mean_image;
% opts.std_image = std_image;
% savename = fullfile(opts.analysis_folder, opts.session, 'mean_std_preStim.mat');
% save(savename, 'mean_image', 'std_image');
% toc
%
%
% this takes a while - case we want to calculate some stats on the trial data - here is percentile
% tic
% p1 = calculatePercentile(opts, 1);
% toc
% load data from behavioral experiment
start_time = tic;
tic
baseline_range = [-1.8 -0.8];
disp('Loading and dff')
vs = loadTrials(opts, 'visual_and_somatosensory','NOT');
[vs_dFF, vs_dFF_zscored, vs_dFF_pca] = calculateDFF(vs, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(vs_dFF_pca, opts, 'Stimulus: V+T PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_vs');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
clear vs
toc

tic
disp('visual')
v = loadTrials(opts, 'visual','NOT');
[v_dFF, v_dFF_zscored, v_dFF_pca] = calculateDFF(v, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(v_dFF_pca, opts, 'Stimulus: V PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_v');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
clear v
toc

tic
disp('tactile')
s = loadTrials(opts, 'somatosensory','NOT');
[s_dFF,s_dFF_zscored, s_dFF_pca] = calculateDFF(s, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(s_dFF_pca, opts, 'Stimulus: T PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_s');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
clear s
toc

tic
disp('none')
n = loadTrials(opts, 'none','NOT');
[n_dFF, n_dFF_zscored, n_dFF_pca] = calculateDFF(n, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(n_dFF_pca, opts, 'Stimulus: None PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_none');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
clear n
toc


disp('Plotting montage figure')
crop = true; 
pca = true;
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_pca');
numRows = 8;
range = [-0.2 0.6];
step = 0.1;

if pca
    imagesToDisplay = montageCustom3(opts, vs_dFF_pca, range, step);
else
    imagesToDisplay = montageCustom3(opts, vs_dFF, range, step);
end
if crop
    if size(imagesToDisplay, 1) == 512 && size(imagesToDisplay, 2) == 512
        mask = rot90(opts.outline, -1);
        rectout = cropByBrainMask(mask);
        sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
        sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
        sizeZ = size(imagesToDisplay, 3);
        vs_list = zeros([sizeX, sizeY, sizeZ]);
        for i = 1:9
            vs_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
        end
    else
        vs_list = imagesToDisplay;
    end
end
%
figure('Name', 'Montage per condition');
tiledLayout = tiledlayout(4, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
% clims = [-0.05 0.05];
map = colormap_BlueWhiteRed();
% map = parula();
nexttile;
if crop
    montage(vs_list, 'Size', [1, size(vs_list,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
colormap(map)
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colorbar
title('Stimulus: Visual + Tactile')
%
nexttile
if pca
    imagesToDisplay = montageCustom3(opts, v_dFF_pca, range, step);
else
    imagesToDisplay = montageCustom3(opts, v_dFF, range, step);
end
if crop
    if size(imagesToDisplay, 1) == 512 && size(imagesToDisplay, 2) == 512
        v_list = zeros([sizeX, sizeY, sizeZ]);
        for i = 1:9
            v_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
        end
    else
        v_list = imagesToDisplay;
    end
    montage(v_list, 'Size', [1, size(v_list,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
colormap(map)
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colorbar
title('Stimulus: Visual') 

nexttile
if pca
    imagesToDisplay = montageCustom3(opts, s_dFF_pca, range, step);
else
    imagesToDisplay = montageCustom3(opts, s_dFF, range, step);
end
if crop
    if size(imagesToDisplay, 1) == 512 && size(imagesToDisplay, 2) == 512
        s_list = zeros([sizeX, sizeY, sizeZ]);
        for i = 1:9
            s_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
        end
    else
        s_list = imagesToDisplay;
    end
    montage(s_list, 'Size', [1, size(s_list,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colormap(map)
colorbar
title('Stimulus: Tactile')
%
nexttile
if pca
    imagesToDisplay = montageCustom3(opts, n_dFF_pca, range, step);
else
    imagesToDisplay = montageCustom3(opts, n_dFF, range, step);
end
if crop
    if size(imagesToDisplay, 1) == 512 && size(imagesToDisplay, 2) == 512
        none_list = zeros([sizeX, sizeY, sizeZ]);
        for i = 1:9
            none_list(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
        end
    else
        none_list = imagesToDisplay;
    end
    montage(none_list, 'Size', [1, size(none_list,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
colormap(map)
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colorbar
title('Stimulus: None')
savefig([savefigtitle '.fig'])
saveas(gcf, [savefigtitle '.png'])


%%                                                                  
disp('Plotting montage figure')
crop = true; 
pca = true;
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage');
numRows = 8;
range = [-0.2 0.6];
step = 0.1;


imagesToDisplay = montageCustom3(opts, vs_dFF, range, step);
if crop
    mask = rot90(opts.outline, -1);
    rectout = cropByBrainMask(mask);
    sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
    sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
    sizeZ = size(imagesToDisplay, 3);
    vs_list_dFF = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        vs_list_dFF(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
end
%
figure('Name', 'Montage per condition');
tiledLayout = tiledlayout(4, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
% clims = [-0.05 0.05];
map = colormap_BlueWhiteRed();
% map = parula();
nexttile;
if crop
    montage(vs_list_dFF, 'Size', [1, size(vs_list_dFF,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
colormap(map)
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colorbar
title('Stimulus: Visual + Tactile')
%
nexttile

imagesToDisplay = montageCustom3(opts, v_dFF, range, step);
if crop
    v_list_dFF = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        v_list_dFF(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(v_list_dFF, 'Size', [1, size(v_list_dFF,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
colormap(map)
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colorbar
title('Stimulus: Visual') 

nexttile

imagesToDisplay = montageCustom3(opts, s_dFF, range, step);
if crop
    s_list_dFF = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        s_list_dFF(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(s_list_dFF, 'Size', [1, size(s_list_dFF,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colormap(map)
colorbar
title('Stimulus: Tactile')
%
nexttile

imagesToDisplay = montageCustom3(opts, n_dFF, range, step);
if crop
    none_list_dFF = zeros([sizeX, sizeY, sizeZ]);
    for i = 1:9
        none_list_dFF(:,:,i) = imagesToDisplay(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
    end
    montage(none_list_dFF, 'Size', [1, size(none_list_dFF,3)]);
else
    montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
end
colormap(map)
clims = [-prctile(imagesToDisplay(:), 99) prctile(imagesToDisplay(:),99)];
set(gca, 'clim', clims);
colorbar
title('Stimulus: None')
savefig([savefigtitle '.fig'])
saveas(gcf, [savefigtitle '.png'])

end_time = toc(start_time);
fprintf('dFF extraction and plotting took %f minutes \n', end_time/60)

%%
v_dFF = permute(v_dFF, [2,3,1]);
s_dFF = permute(s_dFF, [2,3,1]);
vs_dFF = permute(vs_dFF, [2,3,1]);
n_dFF = permute(n_dFF, [2,3,1]);
% min_n_frames = min([size(v_dFF,3), size(n_dFF,3), size(s_dFF, 3), size(vs_dFF, 3)]);
%% z-score in 2D
[width, height, n_frames] = size(v_dFF);
v_dFF2D = reshape(v_dFF, width*height, n_frames);
v_dFF_normalized = zscore(v_dFF2D);

vs_dFF2D = reshape(vs_dFF, width*height, n_frames);
vs_dFF_normalized = zscore(vs_dFF2D);

s_dFF2D = reshape(s_dFF, [], n_frames);
s_dFF_normalized = zscore(s_dFF2D);

n_dFF2D = reshape(n_dFF, width*height, n_frames);
n_dFF_normalized = zscore(n_dFF2D);
%% back to 3D
v_dFF_normalized3D = reshape(v_dFF_normalized, width, height, n_frames);
vs_dFF_normalized3D = reshape(vs_dFF_normalized, width, height, n_frames);
s_dFF_normalized3D = reshape(s_dFF_normalized, width, height, n_frames);
n_dFF_normalized3D = reshape(n_dFF_normalized, width, height, n_frames);
%% plot vs z-scored complete trial - needs cropping - shielding not good in passive sessions
avg2 = zeros(size(n_dFF_normalized3D));
for t = 1:size(avg2, 3)
    avg2(:,:,t) = rot90(squeeze(n_dFF_normalized3D(:,:,t)).*opts.outline_map, -1);
end

figure('Name', 'V+S Full trial z-scored')
montage(avg2);
map = colormap_BlueWhiteRed();
colorbar
set(gca, 'clim', [-2 2]);

h = gca;
gridSize = ceil(sqrt(size(avg2,3)));
rowPos = fix(opts.stimStartFrame / gridSize);
colPos = rem(opts.stimStartFrame, gridSize);

rectX = (h.XLim(2)/gridSize)*(colPos-1);
rectY = (h.YLim(2)/gridSize)*(rowPos-1);

rectWidth = ceil(h.XLim(2)/gridSize);
rectHeight = ceil(h.YLim(2)/gridSize);
% Draw the rectangle
hold on;
rectangle('Position', [rectX, rectY, rectWidth, rectHeight], 'EdgeColor', 'k', 'LineWidth', 2);
hold off;
title(sprintf('Stimulus: Visual, Sampling rate = %d Hz', round(opts.fps)))

%% same as above but cropped
b = squeeze(avg2(:,:,1));
b = b-mean(b(:))/max(b(:));
[~, rectout] = imcrop(b);
%%
sizeX = length(round(rectout(2)):round(rectout(2)+rectout(4)));
sizeY = length(round(rectout(1)):round(rectout(1)+rectout(3)));
sizeZ = size(avg2, 3);
list = zeros([sizeX, sizeY, sizeZ]);
for i = 1:size(avg2,3)
    list(:,:,i) = avg2(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)), i);
end

figure('Name', 'N Full trial z-scored')
montage(list);
map = colormap_BlueWhiteRed();
colorbar
set(gca, 'clim', [-2 2]);

h = gca;
aspectRatio = size(list,2)/size(list,1);
gridSize = ceil(sqrt(size(list,3)*1/aspectRatio));
rowPos = fix(opts.stimStartFrame / gridSize);
colPos = mod(opts.stimStartFrame - 1, gridSize) + 1;

rectX = (h.XLim(2)/gridSize)*(colPos-1);
rectY = (h.YLim(2)/gridSize)*(rowPos-1)*1/aspectRatio;

rectWidth = (h.XLim(2)/(gridSize*aspectRatio));
rectHeight = (h.YLim(2)/gridSize);
% Draw the rectangle
hold on;
rectangle('Position', [rectX, rectY, rectHeight, rectWidth], 'EdgeColor', 'g', 'LineWidth', 2);
hold off;
title(sprintf('Stimulus: None (Gray screen), Sampling rate = %d Hz', round(opts.fps)))

