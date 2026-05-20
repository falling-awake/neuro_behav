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
try
    opts.fps = double(opts.fps);
catch
    opts.fps = double(25);
end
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

cut_session = false;
if strcmp(opts.session, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
    opts = cutSession(opts, 450);
    cut_session = true;
end
if strcmp(opts.session, '240124_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 300);
    cut_session = true;
end
if strcmp(opts.session, '240125_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 350);
    cut_session = true;
end
if strcmp(opts.session, '240126_MG024_tactile__no_cam_MG')
    opts = cutSession(opts, 300);
    cut_session = true;
end


% 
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
start_time = tic;
% lick thresholding during stimulus presentation
timeFromStimOnset = 0.5; % in sec
lickThreshold = 0; % max allowed licks within the selected range
plotLicksHistTactile(opts, timeFromStimOnset, false)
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
tic
disp('Loading lick thresholded trials per condition (max 2 licks within first 500ms from stim onset')

if cut_session
    vs_hit = loadTrials(opts, 'visual_and_somatosensory','H');
    vs_miss = loadTrials(opts, 'visual_and_somatosensory', 'M');
    v_fa = loadTrials(opts, 'visual', 'FA');
    v_cr = loadTrials(opts, 'visual', 'CR');
    s_hit = loadTrials(opts, 'somatosensory', 'H');
    s_miss = loadTrials(opts, 'somatosensory', 'M');
    none_fa = loadTrials(opts, 'none', 'FA');
    none_cr = loadTrials(opts, 'none', 'CR');
else
    vs_hit = loadSelectedTrials(opts, inds_vs_hit);
    vs_miss = loadSelectedTrials(opts, inds_vs_miss);
    v_fa = loadSelectedTrials(opts, inds_vis_fa);
    v_cr = loadSelectedTrials(opts, inds_vis_cr);
    s_hit = loadSelectedTrials(opts, inds_s_hit);
    s_miss = loadSelectedTrials(opts, inds_s_miss);
    none_fa = loadSelectedTrials(opts, inds_none_fa);
    none_cr = loadSelectedTrials(opts, inds_none_cr);
end
disp('Calculating dFF')

baseline_range = [-1.8 -0.8];
[vs_hit_dFF, vs_hit_dFF_zscored, vs_hit_dFF_pca] = calculateDFF(vs_hit, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(vs_hit_dFF_pca, opts, 'Stimulus: V+T, outcome: hit PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_vs_hit');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all

[vs_miss_dFF,vs_miss_dFF_zscored, vs_miss_dFF_pca] = calculateDFF(vs_miss, baseline_range, opts, false, true,'z-score', true);
plotMontageTrialType(vs_miss_dFF_pca, opts, 'Stimulus: V+T, outcome: miss PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_vs_miss');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
[v_fa_dFF, v_fa_dFF_zscored, v_fa_dFF_pca] = calculateDFF(v_fa, baseline_range, opts, false, true,'z-score', true);
plotMontageTrialType(v_fa_dFF_pca, opts, 'Stimulus: V, outcome: FA PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_v_fa');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
[v_cr_dFF, v_cr_dFF_zscored, v_cr_dFF_pca] = calculateDFF(v_cr, baseline_range, opts, false, true, 'z-score', true);
plotMontageTrialType(v_cr_dFF_pca, opts, 'Stimulus: V, outcome: CR PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_v_cr');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
[s_hit_dFF, s_hit_dFF_zscored, s_hit_dFF_pca] = calculateDFF(s_hit, baseline_range, opts, false, true,'z-score', true);
plotMontageTrialType(s_hit_dFF_pca, opts, 'Stimulus: T, outcome: hit PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_s_hit');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
[s_miss_dFF, s_miss_dFF_zscored, s_miss_dFF_pca] = calculateDFF(s_miss, baseline_range, opts, false, true,'z-score', true);
plotMontageTrialType(s_miss_dFF_pca, opts, 'Stimulus: T, outcome: miss PCA first 10 components')
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_s_miss');
saveas(gcf, [savefigtitle '.png'])
savefig([savefigtitle '.fig'])
close all
[none_fa_dFF, none_fa_dFF_zscored, none_fa_dFF_pca] = calculateDFF(none_fa, baseline_range, opts, false, true,'z-score', true);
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

disp('Plotting montage figure')
opts.crop = true;
opts.pca = true;
tic
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_pca');
figname = 'Montages per condition z-scored and PCA on dFF';
opts.range = [-0.2 0.6];
opts.step = 0.1;
try
    [vs_hit_list, vs_miss_list, v_fa_list, v_cr_list, s_hit_list, s_miss_list, none_fa_list, none_cr_list] = plotMontagesPerConditionTactile(opts, vs_hit_dFF_pca, vs_miss_dFF_pca, v_fa_dFF_pca, v_cr_dFF_pca, s_hit_dFF_pca, s_miss_dFF_pca, none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);
catch
    [vs_hit_list, vs_miss_list, v_fa_list, v_cr_list, s_hit_list, s_miss_list, none_fa_list, none_cr_list] = plotMontagesPerConditionTactile(opts, vs_hit_dFF_pca, [], v_fa_dFF_pca, v_cr_dFF_pca, s_hit_dFF_pca, [], none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);

end

savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage');
figname = 'Montages per condition in dFF';
opts.pca = false;
try
    [vs_hit_list_dFF, vs_miss_list_dFF, v_fa_list_dFF, v_cr_list_dFF, s_hit_list_dFF, s_miss_list_dFF, none_fa_list_dFF, none_cr_list_dFF] = plotMontagesPerConditionTactile(opts, vs_hit_dFF, vs_miss_dFF, v_fa_dFF, v_cr_dFF, s_hit_dFF, s_miss_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle);
catch
    [vs_hit_list_dFF, vs_miss_list_dFF, v_fa_list_dFF, v_cr_list_dFF, s_hit_list_dFF, s_miss_list_dFF, none_fa_list_dFF, none_cr_list_dFF] = plotMontagesPerConditionTactile(opts, vs_hit_dFF, [], v_fa_dFF, v_cr_dFF, s_hit_dFF, [], none_fa_dFF, none_cr_dFF, figname, savefigtitle);
end

savefigtitle = fullfile(opts.analysis_folder, opts.session, 'sensory_maps_normalized_pca');
figname = 'Montages sensory maps z-scored and PCA';
v_map_v1 = vs_hit_list - s_hit_list;
v_map_v2 = v_fa_list - none_fa_list;
s_map_v1 = s_hit_list - none_fa_list;
s_map_v2 = vs_hit_list - v_fa_list;
vs_map = vs_hit_list - none_fa_list;
plotSensoryMapsTactile(v_map_v1, v_map_v2, s_map_v1, s_map_v2, vs_map, figname, savefigtitle);

savefigtitle = fullfile(opts.analysis_folder, opts.session, 'sensory_maps');
figname = 'Montage sensory maps';
v_map_v1 = vs_hit_list_dFF - s_hit_list_dFF;
v_map_v2 = v_fa_list_dFF - none_fa_list_dFF;
s_map_v1 = s_hit_list_dFF - none_fa_list_dFF;
s_map_v2 = vs_hit_list_dFF - v_fa_list_dFF;
vs_map = vs_hit_list_dFF - none_fa_list_dFF;
plotSensoryMapsTactile(v_map_v1, v_map_v2, s_map_v1, s_map_v2, vs_map, figname, savefigtitle);

end_time = toc(start_time);
fprintf('dFF extraction and plotting took %f minutes \n', end_time/60)

%%
% disp('Clearing data ...')
% clear vs_hit vs_miss v_hit v_miss s_fa s_cr none_fa none_cr
% clear vs_hit_dFF vs_miss_dFF v_hit_dFF v_miss_dFF s_fa_dFF s_cr_dFF none_fa_dFF none_cr_dFF
disp('Loading trial combinations');
tic
vs_hit = loadTrials(opts, 'visual_and_somatosensory','H');
vs_miss = loadTrials(opts, 'visual_and_somatosensory', 'M');
v_fa = loadTrials(opts, 'visual', 'FA');
v_cr = loadTrials(opts, 'visual', 'CR');
s_hit = loadTrials(opts, 'somatosensory', 'H');
s_miss = loadTrials(opts, 'somatosensory', 'M');
none_fa = loadTrials(opts, 'none', 'FA');
none_cr = loadTrials(opts, 'none', 'CR');
tic
disp('Calculating dFF')
baseline_range = [-1.6 -0.6];
vs_hit_dFF = calculateDFF(vs_hit, baseline_range, opts, false);
vs_hit_dFF = vs_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 

vs_miss_dFF = calculateDFF(vs_miss, baseline_range, opts, false);
vs_miss_dFF = vs_miss_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 

v_fa_dFF = calculateDFF(v_fa, baseline_range, opts, false);
v_fa_dFF = v_fa_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 

v_cr_dFF = calculateDFF(v_cr, baseline_range, opts, false);
v_cr_dFF = v_cr_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 

s_hit_dFF = calculateDFF(s_hit, baseline_range, opts, false);
s_hit_dFF = s_hit_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 

s_miss_dFF = calculateDFF(s_miss, baseline_range, opts, false);
s_miss_dFF = s_miss_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 

none_fa_dFF = calculateDFF(none_fa, baseline_range, opts, false);
none_fa_dFF = none_fa_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 

none_cr_dFF = calculateDFF(none_cr, baseline_range, opts, false);
none_cr_dFF = none_cr_dFF(:, 1:round(opts.preStim*opts.fps + opts.fps*2), :, :); 
toc

%%
% plot per ROI: on average 2.6 min per ROI 
roi_selection = {'SSp-bfd', 'VISp', 'VISa', 'VISal', 'VISrl', 'VISam', 'VISpm', 'VISli'};
tic
disp('Multi ROI figure for vs hit')
savemattitle = fullfile(opts.analysis_folder, opts.session, 'vs_hit_average');
savefigtitle = fullfile(opts.analysis_folder, opts.session, 'ROIs_line_plot');
figure('Name', 'ROIs per condition')
numRows = 4;
numCols = 2;
tiledLayout = tiledlayout(numRows, numCols);
ax1 = nexttile; 
plotMultiROIdFFPanel(ax1, opts, roi_selection, vs_hit_dFF, 'VS Hit', savemattitle)
toc
clear vs_hit_dFF vs_hit

disp('VS miss')
tic
ax2 = nexttile;
savemattitle = fullfile(opts.analysis_folder, opts.session, 'vs_miss_average');
plotMultiROIdFFPanel(ax2, opts, roi_selection, vs_miss_dFF, 'VS Miss', savemattitle)
clear vs_miss_dFF vs_miss
toc

disp('V FA')
tic
ax3 = nexttile;
savemattitle = fullfile(opts.analysis_folder, opts.session, 'v_fa_average');
plotMultiROIdFFPanel(ax3, opts, roi_selection, v_fa_dFF, 'V FA', savemattitle)
clear v_fa_dFF v_fa
toc

disp('V CR')
tic
ax4 = nexttile;
savemattitle = fullfile(opts.analysis_folder, opts.session, 'v_cr_average');
plotMultiROIdFFPanel(ax4, opts, roi_selection, v_cr_dFF, 'V CR', savemattitle)
clear v_cr_dFF v_cr
toc

disp('S Hit')
tic
ax5 = nexttile;
savemattitle = fullfile(opts.analysis_folder, opts.session, 's_hit_average');
plotMultiROIdFFPanel(ax5, opts, roi_selection, s_hit_dFF, 'S Hit', savemattitle)
clear s_hit_dFF s_hit
toc

disp('S Miss')
tic
ax6 = nexttile;
savemattitle = fullfile(opts.analysis_folder, opts.session, 's_miss_average');
plotMultiROIdFFPanel(ax6, opts, roi_selection, s_miss_dFF, 'S CR', savemattitle)
clear s_miss_dFF s_miss
toc

disp('None FA')
tic
ax7 = nexttile;
savemattitle = fullfile(opts.analysis_folder, opts.session, 'none_fa_average');
plotMultiROIdFFPanel(ax7, opts, roi_selection, none_fa_dFF, 'None FA', savemattitle)
clear none_fa_dFF none_fa
toc

disp('None CR')
tic
ax8 = nexttile;
savemattitle = fullfile(opts.analysis_folder, opts.session, 'none_cr_average');
plotMultiROIdFFPanel(ax8, opts, roi_selection, none_cr_dFF, 'None CR', savemattitle)
clear none_cr_dFF none_cr
toc
legend_handle = {'','SSp-bfd','', 'VISp','', 'VISa','', 'VISal','', 'VISrl','', 'VISam','', 'VISpm','', 'VISli'};
legend(legend_handle);
% saveas(gcf, [savemattitle '.png'])
savefig([savefigtitle '.fig'])
linkaxes([ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8], 'y'); 


%%
