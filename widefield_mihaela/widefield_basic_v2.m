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

% this works, ~10 min for pre-stim period
% tic
opts.baseline = [-opts.preStim 0+opts.stimDur];
opts.baseline_dFF = [-1.8 -0.8];
tic
% [mean_image, std_image] = getMeanSTDFullSession(opts);
[mean_image, std_image] = getMeanSTD(opts, opts.baseline); % raw data
toc

opts.mean_image = mean_image;
opts.std_image = std_image;
%
% opts.mean_image = mean_image;
% opts.std_image = std_image;
% savename = fullfile(opts.analysis_folder, opts.session, 'mean_std_preStimStim.mat');
% save(savename, 'mean_image', 'std_image');
% toc

%
% lick thresholding during stimulus presentation
start_time = tic;
timeFromStimOnset = 0.5; % in sec
lickThreshold = 0; % max allowed licks within the selected range
plotLicksHist(opts, timeFromStimOnset, false)

n_stimuli = length(unique(opts.stimulus));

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
if n_stimuli == 4
    vs_hit = loadTrialsPreCropped(opts, 'visual_and_somatosensory', 'H');
    vs_miss = loadTrialsPreCropped(opts, 'visual_and_somatosensory', 'M');
    v_hit = loadTrialsPreCropped(opts, 'visual', 'H');
    v_miss = loadTrialsPreCropped(opts, 'visual', 'M');
    s_fa = loadTrialsPreCropped(opts, 'somatosensory', 'FA');
    s_cr = loadTrialsPreCropped(opts, 'somatosensory', 'CR');
    none_fa = loadTrialsPreCropped(opts, 'none', 'FA');
    none_cr = loadTrialsPreCropped(opts, 'none', 'CR');
else
    v_hit = loadTrialsPreCropped(opts, 'visual_and_somatosensory', 'H');
    v_miss = loadTrialsPreCropped(opts, 'visual', 'M');
    none_fa = loadTrialsPreCropped(opts, 'none', 'FA');
    none_cr = loadTrialsPreCropped(opts, 'none', 'CR');
end
toc
% normalization by subtraction and division of data trial by trial
% tic
% vs_hit = normalizedCondition(opts, vs_hit);
% vs_miss = normalizedCondition(opts, vs_miss);
% v_hit = normalizedCondition(opts, v_hit);
% v_miss = normalizedCondition(opts, v_miss);
% s_fa = normalizedCondition(opts, s_fa);
% s_cr = normalizedCondition(opts, s_cr);
% none_fa = normalizedCondition(opts, none_fa);
% none_cr = normalizedCondition(opts, none_cr);
% toc
% %
% vs_hit_avg = squeeze(nanmean(vs_hit));
% vs_hit_avg = permute(vs_hit_avg, [2,3,1]);
% 
% vs_miss_avg = squeeze(nanmean(vs_miss));
% vs_miss_avg = permute(vs_miss_avg, [2,3,1]);
% 
% v_hit_avg = squeeze(nanmean(v_hit));
% v_hit_avg = permute(v_hit_avg, [2,3,1]);
% 
% v_miss_avg = squeeze(nanmean(v_miss));
% v_miss_avg = permute(v_miss_avg, [2,3,1]);
% 
% s_fa_avg = squeeze(nanmean(s_fa));
% s_fa_avg = permute(s_fa_avg, [2,3,1]);
% 
% s_cr_avg = squeeze(nanmean(s_cr));
% s_cr_avg = permute(s_cr_avg, [2,3,1]);
% 
% none_fa_avg = squeeze(nanmean(none_fa));
% none_fa_avg = permute(none_fa_avg, [2,3,1]);
% 
% none_cr_avg = squeeze(nanmean(none_cr));
% none_cr_avg = permute(none_cr_avg, [2,3,1]);

%
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_session');
% figname = 'Montages per condition: manual z-scoring based on sessions mean and std';
% opts.range = [-0.2 0.6];
% opts.step = 0.1;
% opts.crop = false;
% if n_stimuli == 4
%     try
%         
%     catch
%         [vs_hit_list, vs_miss_list, v_hit_list, v_miss_list, s_fa_list, s_cr_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisual(opts, vs_hit_avg, [], v_hit_avg, [], s_fa_avg, s_cr_avg, none_fa_avg, none_cr_avg, figname, savefigtitle);
%     end
% else
%     [v_hit_list, v_miss_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisualTwoStim(opts, v_hit_dFF_pca, v_miss_dFF_pca, none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);
% end

%
toc
disp('Calculating dFF')
opts.range = [-0.2 0.6];
opts.step = 0.1;
opts.crop = false;
tic
if n_stimuli == 4
    [vs_hit_dFF, vs_hit_dFF_z] = calculateDFF(vs_hit, opts.baseline_dFF, opts, false, true, 'own', false);
    vs_hit_dFF_z = squeeze(nanmean(vs_hit_dFF_z));
    vs_hit_dFF_z = permute(vs_hit_dFF_z, [2,3,1]);
%     plotMontageTrialType(vs_hit_dFF_z, opts, 'Stimulus: V+T, outcome: hit')
%     savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_preNormalized_dFF_vs_hit_v2');
%     saveas(gcf, [savefigtitle '.png'])
%     savefig([savefigtitle '.fig'])
%     close all
end

if n_stimuli == 4
    try
        [vs_miss_dFF, vs_miss_dFF_z] = calculateDFF(vs_miss, opts.baseline_dFF, opts, false, true, 'own', false);
        vs_miss_dFF_z = squeeze(nanmean(vs_miss_dFF_z));
        vs_miss_dFF_z = permute(vs_miss_dFF_z, [2,3,1]);
%         plotMontageTrialType(vs_miss_dFF, opts, 'Stimulus: V+T, outcome: miss')
%         savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_vs_miss_v2');
%         saveas(gcf, [savefigtitle '.png'])
%         savefig([savefigtitle '.fig'])
    catch
        fprintf('No recorded data for VS miss condition')
    end
    close all
end

[v_hit_dFF, v_hit_dFF_z] = calculateDFF(v_hit, opts.baseline_dFF, opts, false, true, 'own', false);
v_hit_dFF_z = squeeze(nanmean(v_hit_dFF_z));
v_hit_dFF_z = permute(v_hit_dFF_z, [2,3,1]);
% plotMontageTrialType(v_hit_dFF, opts, 'Stimulus: V, outcome: hit')
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_preNormalized_dFF_v_hit_v2');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])
% close all

try
    [v_miss_dFF, v_miss_dFF_z] = calculateDFF(v_miss, opts.baseline_dFF, opts, false, true, 'own', false);
    v_miss_dFF_z = squeeze(nanmean(v_miss_dFF_z));
    v_miss_dFF_z = permute(v_miss_dFF_z, [2,3,1]);
%     plotMontageTrialType(v_miss_dFF, opts, 'Stimulus: V, outcome: miss')
%     savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_preNormalized_dFF_v_miss_v2');
%     saveas(gcf, [savefigtitle '.png'])
%     savefig([savefigtitle '.fig'])
%     close all
catch
    fprintf('No recorded data for V miss condition')
end

if n_stimuli == 4
    [s_fa_dFF, s_fa_dFF_z] = calculateDFF(s_fa, opts.baseline_dFF, opts, false, true, 'own', false);
    s_fa_dFF_z = squeeze(nanmean(s_fa_dFF_z));
    s_fa_dFF_z = permute(s_fa_dFF_z, [2,3,1]);
%     plotMontageTrialType(s_fa_dFF, opts, 'Stimulus: T, outcome: FA')
%     savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_preNormalized_dFF_s_fa_v2');
%     saveas(gcf, [savefigtitle '.png'])
%     savefig([savefigtitle '.fig'])
%     
%     close all
%     
    [s_cr_dFF, s_cr_dFF_z] = calculateDFF(s_cr, opts.baseline_dFF, opts, false, true, 'own', false);
    s_cr_dFF_z = squeeze(nanmean(s_cr_dFF_z));
    s_cr_dFF_z = permute(s_cr_dFF_z, [2,3,1]);
%     plotMontageTrialType(s_cr_dFF, opts, 'Stimulus: T, outcome: CR')
%     savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_s_cr_v2');
%     saveas(gcf, [savefigtitle '.png'])
%     savefig([savefigtitle '.fig'])
%     close all
end

[none_fa_dFF, none_fa_dFF_z] = calculateDFF(none_fa, opts.baseline_dFF, opts, false, true, 'own', false);
none_fa_dFF_z = squeeze(nanmean(none_fa_dFF_z));
none_fa_dFF_z = permute(none_fa_dFF_z, [2,3,1]);
% plotMontageTrialType(none_fa_dFF, opts, 'Stimulus: None, outcome: FA')
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_none_fa_v2');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])
% close all

[none_cr_dFF, none_cr_dFF_z] = calculateDFF(none_cr, opts.baseline_dFF, opts, false, true, 'own', false);
none_cr_dFF_z = squeeze(nanmean(none_cr_dFF_z));
none_cr_dFF_z = permute(none_cr_dFF_z, [2,3,1]);
% plotMontageTrialType(none_cr_dFF, opts, 'Stimulus: None, outcome: CR')
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_pca_none_cr_v2');
% saveas(gcf, [savefigtitle '.png'])
% savefig([savefigtitle '.fig'])
% close all
% toc


% opts.crop = true;
% tic
% savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_normalized_pca');
% figname = 'Montages per condition z-scored and PCA on dFF';
% opts.range = [-0.2 0.6];
% opts.step = 0.1;
% 
% if n_stimuli == 4
%     try
%         [vs_hit_list, vs_miss_list, v_hit_list, v_miss_list, s_fa_list, s_cr_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisual(opts, vs_hit_dFF_pca, vs_miss_dFF_pca, v_hit_dFF_pca, v_miss_dFF_pca, s_fa_dFF_pca, s_cr_dFF_pca, none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);
%     catch
%         [vs_hit_list, vs_miss_list, v_hit_list, v_miss_list, s_fa_list, s_cr_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisual(opts, vs_hit_dFF_pca, [], v_hit_dFF_pca, [], s_fa_dFF_pca, s_cr_dFF_pca, none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);
%     end
% else
%     [v_hit_list, v_miss_list, none_fa_list, none_cr_list] = plotMontagesPerConditionVisualTwoStim(opts, v_hit_dFF_pca, v_miss_dFF_pca, none_fa_dFF_pca, none_cr_dFF_pca, figname, savefigtitle);
% end

savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_session_dFF_normalized_own_preStimStim');
figname = 'Montages per condition in dFF (first session normlized)';
opts.pca = false;
opts.crop = false;

if n_stimuli == 4
    try
        [vs_hit_list_dFF, vs_miss_list_dFF, v_hit_list_dFF, v_miss_list_dFF, s_fa_list_dFF, s_cr_list_dFF, none_fa_list_dFF, none_cr_list_dFF] = plotMontagesPerConditionVisual(opts, vs_hit_dFF_z, vs_miss_dFF_z, v_hit_dFF_z, v_miss_dFF_z, s_fa_dFF_z, s_cr_dFF_z, none_fa_dFF_z, none_cr_dFF_z, figname, savefigtitle);
    catch
        [vs_hit_list_dFF, vs_miss_list_dFF, v_hit_list_dFF, v_miss_list_dFF, s_fa_list_dFF, s_cr_list_dFF, none_fa_list_dFF, none_cr_list_dFF] = plotMontagesPerConditionVisual(opts, vs_hit_dFF, [], v_hit_dFF, [], s_fa_dFF, s_cr_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle);
    end
else
     [v_hit_list_dFF, v_miss_list_dFF, none_fa_list_dFF, none_cr_list_dFF] = plotMontagesPerConditionVisualTwoStim(opts, v_hit_dFF, v_miss_dFF, none_fa_dFF, none_cr_dFF, figname, savefigtitle);
end 
clear all
%%

% Plot subtractions
% V map = V+S hit - S FA
% S map = S Fa - None FA
% S map = V+S hit - V hit
% V+S map = V+S hit - None FA
if n_stimuli == 4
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
end
end_time = toc(start_time);
fprintf('dFF extraction and plotting took %f minutes \n', end_time/60)
% clear all
% close all
