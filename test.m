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
% lick thresholding during stimulus presentation
timeFromStimOnset = 0.5; % in sec
lickThreshold = 1; % max allowed licks within the selected range
% plotLicksHistTactile(opts, timeFromStimOnset)
if strcmp(opts.context, 'visual')
    [inds_none_fa, inds_none_cr, inds_vis_hit, inds_vis_miss, inds_vs_hit, inds_vs_miss, inds_s_fa, inds_s_cr] = getTrialsRestrictedLickingVisContext(opts, timeFromStimOnset, lickThreshold);
else
    [inds_none_fa, inds_none_cr, inds_vis_fa, inds_vis_cr, inds_vs_hit, inds_vs_miss, inds_s_hit, inds_s_miss] = getTrialsRestrictedLickingTactContext(opts, timeFromStimOnset, lickThreshold);
end
%%
% this takes a while - case we want to calculate some stats on the trial data - here is percentile
% tic
% p1 = calculatePercentile(opts, 1);
% toc
% load data from behavioral experiment
tic
vs_hit = loadTrials(opts, 'visual_and_somatosensory', 'H');
v_hit = loadTrials(opts, 'visual', 'H');
tic
s_fa = loadTrials(opts, 'somatosensory', 'FA');
none_fa = loadTrials(opts, 'none', 'FA');
s_cr = loadTrials(opts, 'somatosensory', 'CR');
vs_miss = loadTrials(opts, 'visual_and_somatosensory', 'M');
v_miss = loadTrials(opts, 'visual', 'M');
none_cr = loadTrials(opts, 'none', 'CR');
toc
tic
disp('Calculating dFF')
baseline_range = [-1.6 -0.6];
[vs_hit_dFF, ~] = calculateDFF(vs_hit, baseline_range, opts, false, false, false);
vs_hit_dFF = vs_hit_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

vs_miss_dFF = calculateDFF(vs_miss, baseline_range, opts, false, false, false);
vs_miss_dFF = vs_miss_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

s_cr_dFF = calculateDFF(s_cr, baseline_range, opts, false, false, false);
s_cr_dFF = s_cr_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

s_fa_dFF = calculateDFF(s_fa, baseline_range, opts, false, false, false);
s_fa_dFF = s_fa_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :); 

v_hit_dFF = calculateDFF(v_hit, baseline_range, opts, false, false, false);
v_hit_dFF = v_hit_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :); 

v_miss_dFF = calculateDFF(v_miss, baseline_range, opts, false, false, false);
v_miss_dFF = v_miss_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

none_cr_dFF = calculateDFF(none_cr, baseline_range, opts, false, false, false);
none_cr_dFF = none_cr_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

none_fa_dFF = calculateDFF(none_fa, baseline_range, opts, true);
none_fa_dFF = none_fa_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :); 
toc

%%
tic
disp('Calculating AUC for selected ROIs for vs hit vs v hit')
ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, vs_hit_dFF, v_hit_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_vs_hit_v_hit_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'VS hit vs V hit');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs visual hit');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs visual hit');
clim([0.55 0.8]);
axis off
colorbar


tic
disp('Calculating AUC for selected ROIs vs hit vs s fa')
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, vs_hit_dFF, s_fa_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_vs_hit_s_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'VS hit vs S FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs tactile fa');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs tactile fa');
clim([0.55 0.8]);
axis off
colorbar

tic
disp('Calculating AUC for selected ROIs v hit vs none fa')
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, v_hit_dFF, none_fa_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_v_hit_none_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'V hit vs None FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual hit vs none fa');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual hit vs none fa');
clim([0.55 0.8]);
axis off
colorbar


tic
disp('Calculating AUC for selected ROIs s hit vs none fa')
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, s_fa_dFF, none_fa_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_s_fa_none_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'S fa vs None FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Tactile fa vs none fa');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Tactile fa vs none fa');
clim([0.55 0.8]);
axis off
colorbar
%%
tic
disp('Calculating AUC for visual (pooled) vs tactile (pooled)')
AUC_ROI = zeros(1, length(ROI_selection));
condition1 = [v_hit_dFF; v_miss_dFF];
condition2 = [s_fa_dFF; s_cr_dFF];
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, condition1, condition2);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_visual_tactile_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');
clear condition1 condition2

figure('Name', 'Visual vs Tactile');
tiledlayout(2, 1, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual vs tactile');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual vs tactile');
clim([0.55 0.8]);
axis off
colorbar
%%
disp('Calculating AUC for hit vs fa')
AUC_ROI = zeros(1, length(ROI_selection));
condition1 = [v_hit_dFF; vs_hit_dFF];
condition2 = [s_fa_dFF; none_fa_dFF];
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, condition1, condition2);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_hit_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');
clear condition1 condition2

figure('Name', 'HIT vs FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Hit vs FA');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Hit vs FA');
clim([0.55 0.8]);
axis off
colorbar

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Tactile
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%

tic
vs_hit = loadTrials(opts, 'visual_and_somatosensory', 'H');
v_fa = loadTrials(opts, 'visual', 'FA');
s_hit = loadTrials(opts, 'somatosensory', 'H');
none_fa = loadTrials(opts, 'none', 'FA');
s_miss = loadTrials(opts, 'somatosensory', 'M');
vs_miss = loadTrials(opts, 'visual_and_somatosensory', 'M');
v_cr = loadTrials(opts, 'visual', 'CR');
none_cr = loadTrials(opts, 'none', 'CR');
toc
tic
disp('Calculating dFF')
baseline_range = [-1.6 -0.6];
vs_hit_dFF = calculateDFF(vs_hit, baseline_range, opts, false);
vs_hit_dFF = vs_hit_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

vs_miss_dFF = calculateDFF(vs_miss, baseline_range, opts, false);
vs_miss_dFF = vs_miss_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

s_miss_dFF = calculateDFF(s_miss, baseline_range, opts, false);
s_miss_dFF = s_miss_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

s_hit_dFF = calculateDFF(s_hit, baseline_range, opts, true);
s_hit_dFF = s_hit_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :); 

v_fa_dFF = calculateDFF(v_fa, baseline_range, opts, false);
v_fa_dFF = v_fa_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :); 

v_cr_dFF = calculateDFF(v_cr, baseline_range, opts, false);
v_cr_dFF = v_cr_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

none_cr_dFF = calculateDFF(none_cr, baseline_range, opts, false);
none_cr_dFF = none_cr_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :);

none_fa_dFF = calculateDFF(none_fa, baseline_range, opts, true);
none_fa_dFF = none_fa_dFF(:, round(opts.preStim*opts.fps):round(opts.preStim*opts.fps + opts.fps*2), :, :); 
toc
%%
tic
disp('Calculating AUC for selected ROIs for vs hit vs s hit')
ROI_selection = opts.region_acronyms;
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, vs_hit_dFF, s_hit_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_vs_hit_s_hit_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'VS hit vs S hit');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs tactile hit');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs tactile hit');
clim([0.55 0.8]);
axis off
colorbar
%%

tic
disp('Calculating AUC for selected ROIs vs hit vs v fa')
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, vs_hit_dFF, v_fa_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_vs_hit_v_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'VS hit vs V FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs visual fa');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual and tactile hit vs visual fa');
clim([0.55 0.8]);
axis off
colorbar
%%
tic
disp('Calculating AUC for selected ROIs s hit vs none fa')
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, s_hit_dFF, none_fa_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_s_hit_none_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'V hit vs None FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Tactile hit vs none fa');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Tactile hit vs none fa');
clim([0.55 0.8]);
axis off
colorbar
%%

tic
disp('Calculating AUC for selected ROIs v fa vs none fa')
AUC_ROI = zeros(1, length(ROI_selection));
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, v_fa_dFF, none_fa_dFF);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_v_fa_none_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');

figure('Name', 'S fa vs None FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual fa vs none fa');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual fa vs none fa');
clim([0.55 0.8]);
axis off
colorbar
%%
tic
disp('Calculating AUC for visual (pooled) vs tactile (pooled)')
AUC_ROI = zeros(1, length(ROI_selection));
condition1 = [v_hit_dFF; v_miss_dFF];
condition2 = [s_fa_dFF; s_cr_dFF];
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, condition1, condition2);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_visual_tactile_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');
clear condition1 condition2

figure('Name', 'Visual vs Tactile');
tiledlayout(2, 1, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual vs tactile');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Visual vs tactile');
clim([0.55 0.8]);
axis off
colorbar
%%
disp('Calculating AUC for hit vs fa')
AUC_ROI = zeros(1, length(ROI_selection));
condition1 = [v_hit_dFF; vs_hit_dFF];
condition2 = [s_fa_dFF; none_fa_dFF];
for roi = 1:length(ROI_selection)
    try
        AUC_ROI(roi) = AUC_ROI_dFF(opts, ROI_selection{roi}, condition1, condition2);
    catch
        continue
    end
end
toc
savematfile = fullfile(opts.analysis_folder, opts.session, 'AUC_hit_fa_allROI.mat');
save(savematfile, 'ROI_selection', 'AUC_ROI');
clear condition1 condition2

figure('Name', 'HIT vs FA');
tiledlayout(1, 2, 'TileSpacing', 'tight');
nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Hit vs FA');
axis off
colorbar

nexttile;
[~] = plotAUC(opts, ROI_selection, AUC_ROI, 'Hit vs FA');
clim([0.55 0.8]);
axis off
colorbar


