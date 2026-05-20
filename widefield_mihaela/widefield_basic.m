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
% this works
% baseline = [-opts.preStim 0];
% baseline_inds = round(double((opts.preStim+baseline)).*double(opts.fps));
% [mean_image, std_image] = getMeanSTD(opts, baseline, baseline_dFF);
% 
% opts.mean_image = mean_image;
% opts.std_image = std_image;
%
%
% lick thresholding during stimulus presentation
start_time = tic;
timeFromStimOnset = 0.5; % in sec
lickThreshold = 0; % max allowed licks within the selected range
plotLicksHist(opts, timeFromStimOnset, false)

if strcmp(opts.context, 'visual')
    [inds_none_fa, inds_none_cr, inds_vis_hit, inds_vis_miss, inds_vs_hit, inds_vs_miss, inds_s_fa, inds_s_cr] = getTrialsRestrictedLickingVisContext(opts, timeFromStimOnset, lickThreshold);
else
    [inds_none_fa, inds_none_cr, inds_vis_fa, inds_vis_cr, inds_vs_hit, inds_vs_miss, inds_s_hit, inds_s_miss] = getTrialsRestrictedLickingTactContext(opts, timeFromStimOnset, lickThreshold);
end


% this takes a while - case we want to calculate some stats on the trial data - here is percentile
% tic
% p1 = calculatePercentile(opts, 1);
% toc
% load data from behavioral experiment
disp('Loading lick thresholded trials per condition (max 2 licks within first 500ms from stim onset')
tic
vs_hit = loadSelectedTrials(opts, inds_vs_hit);
vs_miss = loadSelectedTrials(opts, inds_vs_miss);
v_hit = loadSelectedTrials(opts, inds_vis_hit);
v_miss = loadSelectedTrials(opts, inds_vis_miss);
s_fa = loadSelectedTrials(opts, inds_s_fa);
s_cr = loadSelectedTrials(opts, inds_s_cr);
none_fa = loadSelectedTrials(opts, inds_none_fa);
none_cr = loadSelectedTrials(opts, inds_none_cr);
toc

disp('Calculating dFF')
baseline_range = [-1.8 -0.8];
tic
[vs_hit_dFF, vs_hit_dFF_zscored, vs_hit_dFF_pca] = calculateDFF(vs_hit, baseline_range, opts, false, true, 'z-score', true);

plotMontageTrialType(vs_hit_dFF_pca, opts, 'Stimulus: V+T, outcome: hit PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_vs_hit');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all

try
    [vs_miss_dFF, vs_miss_dFF_zscored, vs_miss_dFF_pca] = calculateDFF(vs_miss, baseline_range, opts, false, true, 'z-score', true);
    plotMontageTrialType(vs_miss_dFF_pca, opts, 'Stimulus: V+T, outcome: miss PCA first 10 components')
    savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_vs_miss');
    saveas(gcf, [savefigtitle '.png'])
    savefig([savefigtitle '.fig'])
catch
    fprintf('No recorded data for VS miss condition')
end

close all

[v_hit_dFF, v_hit_dFF_zscored, v_hit_dFF_pca] = calculateDFF(v_hit, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(v_hit_dFF_pca, opts, 'Stimulus: V, outcome: hit PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_v_hit');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all

try
    [v_miss_dFF, v_miss_dFF_zscored, v_miss_dFF_pca] = calculateDFF(v_miss, baseline_range, opts, false, true, 'z-score', true);
    plotMontageTrialType(v_miss_dFF_pca, opts, 'Stimulus: V, outcome: miss PCA first 10 components')
    savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_v_miss');
    saveas(gcf, [savefigtitle '.png'])
    savefig([savefigtitle '.fig'])
    close all
catch
    fprintf('No recorded data for V miss condition')
end

[s_fa_dFF, s_fa_dFF_zscored, s_fa_dFF_pca] = calculateDFF(s_fa, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(s_fa_dFF_pca, opts, 'Stimulus: T, outcome: FA PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_s_fa');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])

close all

[s_cr_dFF, s_cr_dFF_zscored, s_cr_dFF_pca] = calculateDFF(s_cr, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(s_cr_dFF_pca, opts, 'Stimulus: T, outcome: CR PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_s_cr');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all

[none_fa_dFF, none_fa_dFF_zscored, none_fa_dFF_pca] = calculateDFF(none_fa, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(none_fa_dFF_pca, opts, 'Stimulus: None, outcome: FA PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_none_fa');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all

[none_cr_dFF, none_cr_dFF_zscored, none_cr_dFF_pca] = calculateDFF(none_cr, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(none_cr_dFF_pca, opts, 'Stimulus: None, outcome: CR PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_none_cr');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
toc

%
opts.crop = true;
tic
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_pca');
figname = 'Montages per condition z-scored and PCA on dFF';
opts.range = [-0.2 0.6];
opts.step = 0.1;

try
    [vs_hit_list, vs_miss_list, v_hit_list, v_miss_list, s_fa_list, s_cr_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisual(opts, vs_hit_dFF_pca, vs_miss_dFF_pca, v_hit_dFF_pca, v_miss_dFF_pca, s_fa_dFF_pca, s_cr_dFF_pca, none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);
catch
    [vs_hit_list, vs_miss_list, v_hit_list, v_miss_list, s_fa_list, s_cr_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisual(opts, vs_hit_dFF_pca, [], v_hit_dFF_pca, [], s_fa_dFF_pca, s_cr_dFF_pca, none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);
end
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage');
figname = 'Montages per condition in dFF';
opts.pca = false;
try
    [vs_hit_list_dFF, vs_miss_list_dFF, v_hit_list_dFF, v_miss_list_dFF, s_fa_list_dFF, s_cr_list_dFF, none_fa_list_dFF, none_cr_list_dFF] = plotMontagesPerConditionVisual(opts, vs_hit_dFF, vs_miss_dFF, v_hit_dFF, v_miss_dFF, s_fa_dFF, s_cr_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle);
catch
    [vs_hit_list_dFF, vs_miss_list_dFF, v_hit_list_dFF, v_miss_list_dFF, s_fa_list_dFF, s_cr_list_dFF, none_fa_list_dFF, none_cr_list_dFF] = plotMontagesPerConditionVisual(opts, vs_hit_dFF, [], v_hit_dFF, [], s_fa_dFF, s_cr_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle);
end
%
% Plot subtractions
% V map = V+S hit - S FA
% S map = S Fa - None FA
% S map = V+S hit - V hit
% V+S map = V+S hit - None FA
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'sensory_maps_normalized_pca');
figname = 'Montages sensory maps z-scored and PCA';
v_map_v1 = vs_hit_list - s_fa_list;
v_map_v2 = v_hit_list - none_fa_list;
s_map_v1 = s_fa_list - none_fa_list;
s_map_v2 = vs_hit_list - v_hit_list;
vs_map = vs_hit_list - none_fa_list;
plotSensoryMapsVisual(v_map_v1, v_map_v2, s_map_v1, s_map_v2, vs_map, figname, savefigtitle);

savefigtitle = fullfile(opts.analysis_folder, opts.session, 'sensory_maps');
figname = 'Montages sensory maps';
v_map_v1 = vs_hit_list_dFF - s_fa_list_dFF;
v_map_v2 = v_hit_list_dFF - none_fa_list_dFF;
s_map_v1 = s_fa_list_dFF - none_fa_list_dFF;
s_map_v2 = vs_hit_list_dFF - v_hit_list_dFF;
vs_map = vs_hit_list_dFF - none_fa_list_dFF;
plotSensoryMapsVisual(v_map_v1, v_map_v2, s_map_v1, s_map_v2, vs_map, figname, savefigtitle);
end_time = toc(start_time);
fprintf('dFF extraction and plotting took %f minutes \n', end_time/60)
% clear all
% close all

%%
v_hit_dFF = permute(v_hit_dFF, [2,3,1]);
v_miss_dFF = permute(v_miss_dFF, [2,3,1]);
s_fa_dFF = permute(s_fa_dFF, [2,3,1]);
s_cr_dFF = permute(s_cr_dFF, [2,3,1]);
vs_hit_dFF = permute(vs_hit_dFF, [2,3,1]);
vs_miss_dFF = permute(vs_miss_dFF, [2,3,1]);
%%
none_fa_dFF = permute(none_fa_dFF, [2,3,1]);
none_cr_dFF = permute(none_cr_dFF, [2,3,1]);

n_frames = min([size(v_hit_dFF,3), size(v_miss_dFF,3), size(none_cr_dFF,3), size(none_fa_dFF,3), size(s_fa_dFF, 3), size(s_cr_dFF, 3), size(vs_hit_dFF, 3), size(vs_miss_dFF,3)]);

v_hit_dFF = v_hit_dFF(:,:, 1:n_frames);
v_miss_dFF = v_miss_dFF(:,:,1:n_frames);
s_fa_dFF = s_fa_dFF(:,:,1:n_frames);
s_cr_dFF = s_cr_dFF(:,:,1:n_frames);
vs_hit_dFF = vs_hit_dFF(:,:,1:n_frames);
vs_miss_dFF = vs_miss_dFF(:,:,1:n_frames);
none_fa_dFF = none_fa_dFF(:,:,1:n_frames);
none_cr_dFF = none_cr_dFF(:,:,1:n_frames);
%%
[width, height, ~] = size(v_hit_dFF);
v_hit_dFF2D = reshape(v_hit_dFF, width*height, n_frames);
v_hit_dFF_normalized = zscore(v_hit_dFF2D);

v_miss_dFF2D = reshape(v_miss_dFF, width*height, n_frames);
v_miss_dFF_normalized = zscore(v_hit_dFF2D);

vs_hit_dFF2D = reshape(vs_hit_dFF, width*height, n_frames);
vs_hit_dFF_normalized = zscore(vs_hit_dFF2D);

vs_miss_dFF2D = reshape(vs_miss_dFF, width*height, n_frames);
vs_miss_dFF_normalized = zscore(vs_miss_dFF2D);

s_fa_dFF2D = reshape(s_fa_dFF, width*height, n_frames);
s_fa_dFF_normalized = zscore(s_fa_dFF2D);

s_cr_dFF2D = reshape(s_cr_dFF, width*height, n_frames);
s_cr_dFF_normalized = zscore(s_cr_dFF2D);

none_fa_dFF2D = reshape(none_fa_dFF, width*height, n_frames);
none_fa_dFF_normalized = zscore(none_fa_dFF2D);

none_cr_dFF2D = reshape(none_cr_dFF, width*height, n_frames);
none_cr_dFF_normalized = zscore(none_cr_dFF2D);
%% back to 3D
v_hit_dFF_normalized3D = reshape(v_hit_dFF_normalized, width, height, n_frames);
v_miss_dFF_normalized3D = reshape(v_miss_dFF_normalized, width, height, n_frames);

vs_hit_dFF_normalized3D = reshape(vs_hit_dFF_normalized, width, height, n_frames);
vs_miss_dFF_normalized3D = reshape(vs_miss_dFF_normalized, width, height, n_frames);

s_fa_dFF_normalized3D = reshape(s_fa_dFF_normalized, width, height, n_frames);
s_cr_dFF_normalized3D = reshape(s_cr_dFF_normalized, width, height, n_frames);

none_fa_dFF_normalized3D = reshape(none_fa_dFF_normalized, width, height, n_frames);
none_cr_dFF_normalized3D = reshape(none_cr_dFF_normalized, width, height, n_frames);
%%
avg2 = zeros(size(s_fa_dFF_normalized3D));
for t = 1:size(avg2, 3)
    avg2(:,:,t) = rot90(squeeze(s_fa_dFF_normalized3D(:,:,t)).*opts.outline_map, -1);
end
s_fa_zscore = avg2;
%%
figure;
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

figure('Name', 'V Full trial z-scored')
montage(list);
map = colormap_BlueWhiteRed();
colorbar
set(gca, 'clim', [-2.5 2.5]);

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
title(sprintf('Stimulus: None, Outcome: Correct Rejection, Sampling rate = %d Hz', round(opts.fps)))
%% sensory maps in z-score


%%
% disp('Loading trial combinations');
% tic
% vs_hit = loadTrials(opts, 'visual_and_somatosensory','H');
% vs_miss = loadTrials(opts, 'visual_and_somatosensory', 'M');
% v_hit = loadTrials(opts, 'visual', 'H');
% v_miss = loadTrials(opts, 'visual', 'M');
% s_fa = loadTrials(opts, 'somatosensory', 'FA');
% s_cr = loadTrials(opts, 'somatosensory', 'CR');
% none_fa = loadTrials(opts, 'none', 'FA');
% none_cr = loadTrials(opts, 'none', 'CR');
% tic
% disp('Calculating dFF')
% baseline_range = [-1.6 -0.6];
% vs_hit_dFF = calculateDFF(vs_hit, baseline_range, opts, false);
% vs_hit_dFF = vs_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% 
% vs_miss_dFF = calculateDFF(vs_miss, baseline_range, opts, false);
% vs_miss_dFF = vs_miss_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% 
% v_hit_dFF = calculateDFF(v_hit, baseline_range, opts, false);
% v_hit_dFF = v_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% 
% v_miss_dFF = calculateDFF(v_miss, baseline_range, opts, false);
% v_miss_dFF = v_miss_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% 
% s_fa_dFF = calculateDFF(s_fa, baseline_range, opts, false);
% s_fa_dFF = s_fa_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% 
% s_cr_dFF = calculateDFF(s_cr, baseline_range, opts, false);
% s_cr_dFF = s_cr_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% 
% none_fa_dFF = calculateDFF(none_fa, baseline_range, opts, false);
% none_fa_dFF = none_fa_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% 
% none_cr_dFF = calculateDFF(none_cr, baseline_range, opts, false);
% none_cr_dFF = none_cr_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
% toc
% 
% %%
% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% 
% % plot per ROI: on average 2.6 min per ROI 
% baseline_range = [-1.6 -0.6];
% roi_selection = {'SSp-bfd', 'VISp', 'VISa', 'VISal', 'VISrl', 'VISam', 'VISpm', 'VISli'};
% tic
% disp('Multi ROI figure for vs hit')
% vs_hit = loadTrials(opts, 'visual_and_somatosensory','H');
% vs_hit_dFF = calculateDFF(vs_hit, baseline_range, opts, true);
% vs_hit_dFF = vs_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'vs_hit_average');
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'ROIs_line_plot');
% figure('Name', 'ROIs per condition');
% numRows = 4;
% numCols = 2;
% tiledLayout = tiledlayout(numRows, numCols, 'TileSpacing', 'tight', 'Padding', 'tight');
% ax1 = nexttile; 
% plotMultiROIdFFPanel(ax1, opts, roi_selection, vs_hit_dFF, 'VS Hit', savemattitle)
% toc
% clear vs_hit_dFF vs_hit
% 
% tic
% disp('VS miss')
% vs_miss = loadTrials(opts, 'visual_and_somatosensory', 'M');
% vs_miss_dFF = calculateDFF(vs_miss, baseline_range, opts, true);
% vs_miss_dFF = vs_miss_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% 
% ax2 = nexttile;
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'vs_miss_average');
% plotMultiROIdFFPanel(ax2, opts, roi_selection, vs_miss_dFF, 'VS Miss', savemattitle)
% clear vs_miss_dFF vs_miss
% toc
% 
% disp('V hit')
% tic
% v_hit = loadTrials(opts, 'visual', 'H');
% v_hit_dFF = calculateDFF(v_hit, baseline_range, opts, true);
% v_hit_dFF = v_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% ax3 = nexttile;
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'v_hit_average');
% plotMultiROIdFFPanel(ax3, opts, roi_selection, v_hit_dFF, 'V Hit', savemattitle)
% clear v_hit_dFF v_hit
% toc
% 
% disp('V miss')
% tic
% v_miss = loadTrials(opts, 'visual', 'M');
% v_miss_dFF = calculateDFF(v_miss, baseline_range, opts, true);
% v_miss_dFF = v_miss_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% ax4 = nexttile;
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'v_miss_average');
% plotMultiROIdFFPanel(ax4, opts, roi_selection, v_miss_dFF, 'V Miss', savemattitle)
% clear v_miss_dFF v_miss
% toc
% 
% disp('S FA')
% tic
% s_fa = loadTrials(opts, 'somatosensory', 'FA');
% s_fa_dFF = calculateDFF(s_fa, baseline_range, opts, true);
% s_fa_dFF = s_fa_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% ax5 = nexttile;
% savemattitle = fullfile(opts.analysis_folder, opts.session, 's_fa_average');
% plotMultiROIdFFPanel(ax5, opts, roi_selection, s_fa_dFF, 'S FA', savemattitle)
% clear s_fa_dFF s_fa
% toc
% 
% disp('S CR')
% tic
% s_cr = loadTrials(opts, 'somatosensory', 'CR');
% s_cr_dFF = calculateDFF(s_cr, baseline_range, opts, true);
% s_cr_dFF = s_cr_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% ax6 = nexttile;
% savemattitle = fullfile(opts.analysis_folder, opts.session, 's_cr_average');
% plotMultiROIdFFPanel(ax6, opts, roi_selection, s_cr_dFF, 'S CR', savemattitle)
% clear s_cr_dFF s_cr
% toc
% 
% disp('None FA')
% tic
% none_fa = loadTrials(opts, 'none', 'FA');
% none_fa_dFF = calculateDFF(none_fa, baseline_range, opts, true);
% none_fa_dFF = none_fa_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% ax7 = nexttile;
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'none_fa_average');
% plotMultiROIdFFPanel(ax7, opts, roi_selection, none_fa_dFF, 'None FA', savemattitle)
% clear none_fa_dFF none_fa
% toc
% 
% disp('None CR')
% tic
% none_cr = loadTrials(opts, 'none', 'CR');
% none_cr_dFF = calculateDFF(none_cr, baseline_range, opts, true);
% none_cr_dFF = none_cr_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :);
% ax8 = nexttile;
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'none_cr_average');
% plotMultiROIdFFPanel(ax8, opts, roi_selection, none_cr_dFF, 'None CR', savemattitle)
% clear none_cr_dFF none_cr
% toc
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% % saveas(gcf, [savemattitle '.png'])
% savefig([savefigtitle '.fig'])
% linkaxes([ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8], 'y'); 

%%
% same thing for lick restricted data




%
% tic
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_lickrestricted');
% numRows = 8;
% range = [-0.2 0.6];
% step = 0.1;
% figure('Name', 'Montage per condition');
% tiledLayout = tiledlayout(numRows, 1, 'TileSpacing', 'none', 'Padding', 'none');
% nexttile;
% imagesToDisplay = montageCustom(opts, vs_hit_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1, size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('VS Hit')
% 
% nexttile
% imagesToDisplay = montageCustom(opts, vs_miss_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1 size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('VS Miss')
% 
% nexttile
% imagesToDisplay = montageCustom(opts, v_hit_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1 size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('V Hit')
% 
% nexttile
% imagesToDisplay = montageCustom(opts, v_miss_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1 size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('V Miss')
% 
% nexttile
% imagesToDisplay = montageCustom(opts, s_fa_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1 size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('S FA')
% 
% nexttile
% imagesToDisplay = montageCustom(opts, s_cr_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1 size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('S CR')
% 
% nexttile
% imagesToDisplay = montageCustom(opts, none_fa_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1 size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('None FA')
% 
% nexttile
% imagesToDisplay = montageCustom(opts, none_cr_dFF, range, step);
% montage(imagesToDisplay, 'Size', [1 size(imagesToDisplay,3)]);
% clims = [prctile(imagesToDisplay(:), 1) prctile(imagesToDisplay(:),99)];
% colormap parula
% clim(clims)
% colorbar
% title('None CR')
% toc
% savefig([savefigtitle '.fig'])
% saveas(gcf, [savefigtitle '.png'])
% %%
% 
% roi_selection = {'SSp-bfd', 'VISp', 'VISa', 'VISal', 'VISrl', 'VISam', 'VISpm', 'VISli'};
% tic
% disp('Multi ROI figure for vs hit')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'vs_hit_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, vs_hit_dFF, 'VS_Hit', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
% 
% tic
% disp('Multi ROI figure for vs miss')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'vs_miss_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, vs_miss_dFF, 'VS_Miss', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
% 
% tic
% disp('Multi ROI figure for v hit')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'v_hit_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, v_hit_dFF, 'V_Hit', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
% 
% tic
% disp('Multi ROI figure for v miss')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'v_miss_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, v_miss_dFF, 'V_Miss', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
% 
% tic
% disp('Multi ROI figure for s fa')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 's_fa_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, s_fa_dFF, 'S_FA', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
% 
% tic
% disp('Multi ROI figure for s cr')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 's_cr_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, s_cr_dFF, 'S_CR', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
% 
% tic
% disp('Multi ROI figure for n fa')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'n_fa_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, none_fa_dFF, 'N_FA', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
% 
% tic
% disp('Multi ROI figure for n cr')
% savemattitle = fullfile(opts.analysis_folder, opts.session, 'n_cr_lickrestricted_average');
% plotMultiROIdFF(opts, roi_selection, none_cr_dFF, 'N_CR', savemattitle)
% legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
% legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
% savefig([savemattitle '.fig'])
% toc
%%
tic
plotROIdFF(opts, 'VISp', vs_hit_dFF, 'VISp')
toc

%% mean -> permute
vs_hit_dFF = squeeze(nanmean(vs_hit_dFF));
vs_hit_dFF = permute(vs_hit_dFF, [2,3,1]);
vs_hit_dFF2 = squeeze(nanmean(vs_hit_dFF2));
vs_hit_dFF2 = permute(vs_hit_dFF2, [2,3,1]);
v_hit_dFF = squeeze(nanmean(v_hit_dFF));
v_hit_dFF = permute(v_hit_dFF, [2,3,1]);
v_miss_dFF = squeeze(nanmean(v_miss_dFF));
v_miss_dFF = permute(v_miss_dFF, [2,3,1]);
s_fa_dFF = squeeze(nanmean(s_fa_dFF));
s_fa_dFF = permute(s_fa_dFF, [2,3,1]);
s_cr_dFF = squeeze(nanmean(s_cr_dFF));
s_cr_dFF = permute(s_cr_dFF, [2,3,1]);
s_hit_dFF = squeeze(nanmean(s_hit_dFF));
s_hit_dFF = permute(s_hit_dFF, [2,3,1]);
s_miss_dFF = squeeze(nanmean(vs_hit_dFF));
s_miss_dFF = permute(s_miss_dFF, [2,3,1]);
v_fa_dFF = squeeze(nanmean(v_fa_dFF));
v_fa_dFF = permute(v_fa_dFF, [2,3,1]);
v_cr_dFF = squeeze(nanmean(v_cr_dFF));
v_cr_dFF = permute(v_cr_dFF, [2,3,1]);
%% plotting visual stim in two contexts
figure;
v_fa_dFF = v_fa_dFF(:,:,1:size(v_hit_dFF,3));
v_fa_dFF_mean = squeeze(mean(v_fa_dFF(:,:,opts2.stimStartFrame+round(opts2.fps*0):opts2.stimStartFrame+round(opts2.fps*1)),3));
v_hit_dFF_mean = squeeze(mean(v_hit_dFF(:,:,opts.stimStartFrame+round(opts.fps*0):opts.stimStartFrame+round(opts.fps*1)),3));
subplot(1,2,1)
imagesc(v_hit_dFF_mean, [0 0.1])
pbaspect([1 1 1]);
colorbar
subplot(1,2,2)
imagesc(v_fa_dFF_mean, [0 0.1])
pbaspect([1 1 1]);
cm = colormap_BlueWhiteRed();
colormap(gca, cm);
colorbar
%%
s_fa_dFF = s_fa_dFF(:,:,1:size(s_hit_dFF,3));
s_cr_dFF = s_cr_dFF(:,:,1:size(s_hit_dFF,3));
s_cr_dFF_mean = squeeze(nanmean(s_cr_dFF(:,:,opts.stimStartFrame+round(opts.fps*0):opts.stimStartFrame+round(opts.fps*0.5)),3));
s_fa_dFF_mean = squeeze(nanmean(s_fa_dFF(:,:,opts.stimStartFrame+round(opts.fps*0):opts.stimStartFrame+round(opts.fps*0.5)),3));
s_hit_dFF_mean = squeeze(nanmean(s_hit_dFF(:,:,opts2.stimStartFrame+round(opts2.fps*0):opts2.stimStartFrame+round(opts2.fps*0.5)),3));
figure;
subplot(1,2,1)
imagesc(s_cr_dFF_mean, [0 0.1])
pbaspect([1 1 1]);
colormap(gca, cm);
colorbar
subplot(1,2,2)
imagesc(s_hit_dFF_mean, [0 0.1])
pbaspect([1 1 1]);
colormap(gca, cm);
colorbar
%%  YAREN data from here on load the data (takes 5 min for data at 50Hz, about 20 trials per condition)
analysis_folder = 'E:\data\analysis\';
session = '230417_YA016__no_cam_MG';
% dataframe prepared with a python script
optsYA = load([analysis_folder session '\behaviour_imaging_synched.mat']);
optsYA.analysis_folder = analysis_folder;
optsYA.session = session;
optsYA.N_TRIALS = length(optsYA.stimulus);
optsYA.trials = cell(1, optsYA.N_TRIALS);
optsYA.imgSize = [512,512];
optsYA = getPreStim(optsYA);
optsYA = getStimDuration(optsYA);
optsYA = getActiveTrials(optsYA, 20); % window_size = 20
optsYA.fps = double(optsYA.fps);
optsYA.stimStartFrame = round(optsYA.preStim*optsYA.fps);
for k = 1:optsYA.N_TRIALS
    optsYA.trials{k} = ['Trial_' int2str(k) '.mat'];
end
%%
tic
vs_opto = loadTrials(optsYA, 'visual_and_somatosensory',true);
vs_noopto = loadTrials(optsYA, 'visual_and_somatosensory', false);
% v_opto = loadTrials(optsYA, 'visual', true);
% v_noopto = loadTrials(optsYA, 'visual', false);
% s_opto = loadTrials(optsYA, 'somatosensory', true);
% s_noopto = loadTrials(optsYA, 'somatosensory', false);
toc
%% calculate dFF (12 min for 50 Hz data, about 20 trials per condition)
tic
baseline_range = [-1.6 -0.6]; % in sec, relative to stimulus onset (0)
vs_opto_dFF = calculateDFF(vs_opto, baseline_range, optsYA, false);
vs_noopto_dFF = calculateDFF(vs_noopto, baseline_range, optsYA, false);
% v_opto_dFF = calculateDFF(v_opto, baseline_range, optsYA, false);
% v_noopto_dFF = calculateDFF(v_noopto,baseline_range, optsYA, false); 
% s_opto_dFF = calculateDFF(s_opto, baseline_range, optsYA, false);
% s_noopto_dFF = calculateDFF(s_noopto, baseline_range, optsYA, false);
toc

%% reshape and downsample (for Musall visualization tool)
vs_opto_dFF = squeeze(mean(vs_opto_dFF));
vs_opto_dFF = permute(vs_opto_dFF, [2,3,1]);
% vs_opto_dFF = resample(vs_opto_dFF, 1, 2, 'Dimension', 3);
vs_noopto_dFF = squeeze(mean(vs_noopto_dFF));
vs_noopto_dFF = permute(vs_noopto_dFF, [2,3,1]);
% vs_noopto_dFF = resample(vs_noopto_dFF, 1, 2, 'Dimension', 3);
% v_opto_dFF = squeeze(mean(v_opto_dFF));
% v_opto_dFF = permute(v_opto_dFF, [2,3,1]);
% v_opto_dFF = resample(v_opto_dFF, 1, 2, 'Dimension', 3);
% v_noopto_dFF = squeeze(mean(v_noopto_dFF));
% v_noopto_dFF = permute(v_noopto_dFF, [2,3,1]);
% v_noopto_dFF = resample(v_noopto_dFF, 1, 2, 'Dimension', 3);
% s_opto_dFF = squeeze(mean(s_opto_dFF));
% s_opto_dFF = permute(s_opto_dFF, [2,3,1]);
% s_opto_dFF = resample(s_opto_dFF, 1, 2, 'Dimension', 3);
% s_noopto_dFF = squeeze(mean(s_noopto_dFF));
% s_noopto_dFF = permute(s_noopto_dFF, [2,3,1]);
% s_noopto_dFF = resample(s_noopto_dFF, 1, 2, 'Dimension', 3);
%% update opts
optsYA.stimStartFrame = round(optsYA.stimStartFrame/2);
optsYA.fps = optsYA.fps/2;

%% select timing, plot for vs stim
cm = colormap_BlueWhiteRed();
vs_noopto_mean = nanmean(vs_noopto_dFF(:,:,optsYA.stimStartFrame+round(optsYA.fps*0.5):optsYA.stimStartFrame+round(optsYA.fps*1.5)),3);
vs_opto_mean = nanmean(vs_opto_dFF(:,:,optsYA.stimStartFrame+round(optsYA.fps*0.5):optsYA.stimStartFrame+round(optsYA.fps*1.5)),3);
figure('Name', 'No-opto vs opto side by side')
subplot(1,2,1)
imagesc(vs_noopto_mean, [-0.01 0.01])
pbaspect([1 1 1]);
colormap(gca, cm);
colorbar
subplot(1,2,2)
imagesc(vs_opto_mean, [-0.01 0.01])
pbaspect([1 1 1]);
colormap(gca, cm);
colorbar
%% plot difference
cm = colormap_BlueWhiteRed();
figure('Name', 'Opto-nonopto subtracted gauss sigma 0.7')
vs_comparison = vs_opto_dFF - vs_noopto_dFF;
vs_comparison = nanmean(vs_comparison(:,:,optsYA.stimStartFrame+round(optsYA.fps*0.5):optsYA.stimStartFrame+round(optsYA.fps*1.5)),3);
imagesc(imgaussfilt(vs_comparison,0.7), [-0.003 0.003]);
pbaspect([1 1 1])
colormap(gca, cm)
% colormap bluewhitered
colorbar

%% subtract conditions to visualize better
v_comparison = v_opto_dFF - v_noopto_dFF;
s_comparison = s_opto_dFF - s_noopto_dFF;

%% Functions 














    