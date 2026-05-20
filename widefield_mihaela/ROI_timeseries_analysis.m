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
ROI_mat = load(fullfile(opts.analysis_folder, opts.session, 'ROI_mat.mat'));
field = fieldnames(ROI_mat);
ROI_mat = ROI_mat.(field{1});
%% z-score before dFF
ROI_mat_zscored = permute(ROI_mat, [2, 1, 3]);
shapes = size(ROI_mat_zscored);
ROI_mat_zscored = reshape(ROI_mat_zscored, size(ROI_mat_zscored, 1), []);
ROI_mat_zscored = zscore(ROI_mat_zscored, 1, 2);
ROI_mat_zscored = reshape(ROI_mat_zscored, shapes);
ROI_mat_zscored = permute(ROI_mat_zscored, [2, 1, 3]);
%% plot ROI timeseries one figure per condition
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp'};
stimulus = 'visual_and_somatosensory';
outcome = 'H';
gridSize = ceil(sqrt(length(ROIs_interest)));
figure('Name', 'Raw fluorescence ROIs timeseries');
tiledLayout = tiledlayout(gridSize, gridSize, 'TileSpacing', 'tight', 'Padding', 'tight');
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), opts.region_acronyms, 'UniformOutput', true));
for ROI_i = 1:length(ROI_inds)
    nexttile;
    roi_data = squeeze(ROI_mat_zscored(inds, ROI_inds(ROI_i), :));
    y = mean(roi_data);
    x = (1:length(y))*(1/opts.fps)-opts.preStim; %time in min
    std_data = std(roi_data);
    sem_data = std_data/sqrt(size(roi_data,1));
    curve1 = y + sem_data;
    curve2 = y - sem_data;
    x2 = [x, fliplr(x)];
    inBetween = [curve1, fliplr(curve2)];
    ax = gca;
    fill(ax, x2, inBetween,'b', 'FaceAlpha',0.5);
    hold on;
    plot(ax, x, y, 'LineWidth', 2);
    hold on
    xline(-1.8);
    hold on
    xline(-0.8);
    title(opts.region_acronyms{ROI_inds(ROI_i)})
end

%% multi ROI panel
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp'};
legend_handle = cell(1, length(ROIs_interest));
for i = 1:length(ROIs_interest)
    legend_handle{2*i-1} = ROIs_interest{i};
    legend_handle{2*i} = '';
end
figure('Name', 'Raw fluorescence ROIs timeseries');
tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), opts.region_acronyms, 'UniformOutput', true));

stimulus = 'visual_and_somatosensory';
outcome = 'H';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax1 = nexttile;
plotMultiROIdFFPanel_fromMat(ax1, opts, ROI_mat_zscored, inds, ROI_inds, 'V+T Hit');
ylabel('z-scored F')

stimulus = 'visual_and_somatosensory';
outcome = 'M';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax2 = nexttile;
plotMultiROIdFFPanel_fromMat(ax2, opts, ROI_mat_zscored, inds, ROI_inds, 'V+T Miss');
ylabel('z-scored F')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'H';
else
    outcome = 'FA';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax3 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_zscored, inds, ROI_inds, 'Visual Hit');
else
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_zscored, inds, ROI_inds, 'Visual FA');
end
ylabel('z-scored F')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'M';
else
    outcome = 'CR';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax4 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_zscored, inds, ROI_inds, 'Visual Miss');
else
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_zscored, inds, ROI_inds, 'Visual CR');
end
ylabel('z-scored F')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'FA';
else
    outcome = 'H';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax5 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_zscored, inds, ROI_inds, 'Tactile FA');
else
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_zscored, inds, ROI_inds, 'Tactile Hit');
end
ylabel('z-scored F')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'CR';
else
    outcome = 'M';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax6 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_zscored, inds, ROI_inds, 'Tactile CR');
else
    plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_zscored, inds, ROI_inds, 'Tactile M');
end
ylabel('z-scored F')

stimulus = 'none';
outcome = 'FA';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax7 = nexttile;
plotMultiROIdFFPanel_fromMat(ax7, opts, ROI_mat_zscored, inds, ROI_inds, 'None FA');
ylabel('z-scored F')

stimulus = 'none';
outcome = 'CR';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax8 = nexttile;
plotMultiROIdFFPanel_fromMat(ax8, opts, ROI_mat_zscored, inds, ROI_inds, 'None CR');
legend(legend_handle);
ylabel('z-scored F')
linkaxes([ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8], 'xy'); 
sgtitle('Z-scored raw fluorescence')
%% calculate dFF on pre zscored data
baseline_range = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
ROI_mat_dFF = zeros(size(ROI_mat_zscored));
for trial_i = 1:size(ROI_mat_zscored, 1)
    for roi_i = 1:size(ROI_mat_zscored, 2)
        trial_vector = squeeze(ROI_mat_zscored(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp'};
legend_handle = cell(1, length(ROIs_interest));
for i = 1:length(ROIs_interest)
    legend_handle{2*i-1} = ROIs_interest{i};
    legend_handle{2*i} = '';
end
figure('Name', 'dFF on pre-normalized data');
tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), opts.region_acronyms, 'UniformOutput', true));

stimulus = 'visual_and_somatosensory';
outcome = 'H';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax1 = nexttile;
plotMultiROIdFFPanel_fromMat(ax1, opts, ROI_mat_dFF, inds, ROI_inds, 'V+T Hit');
ylabel('dFF')

stimulus = 'visual_and_somatosensory';
outcome = 'M';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax2 = nexttile;
plotMultiROIdFFPanel_fromMat(ax2, opts, ROI_mat_dFF, inds, ROI_inds, 'V+T Miss');
ylabel('dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'H';
else
    outcome = 'FA';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax3 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual Hit');
else
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual FA');
end
ylabel('dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'M';
else
    outcome = 'CR';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax4 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual Miss');
else
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual CR');
end
ylabel('dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'FA';
else
    outcome = 'H';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax5 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile FA');
else
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile Hit');
end
ylabel('dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'CR';
else
    outcome = 'M';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax6 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile CR');
else
   plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile Miss');
end
ylabel('dFF')

stimulus = 'none';
outcome = 'FA';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax7 = nexttile;
plotMultiROIdFFPanel_fromMat(ax7, opts, ROI_mat_dFF, inds, ROI_inds, 'None FA');
ylabel('dFF')

stimulus = 'none';
outcome = 'CR';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax8 = nexttile;
plotMultiROIdFFPanel_fromMat(ax8, opts, ROI_mat_dFF, inds, ROI_inds, 'None CR');
legend(legend_handle);
ylabel('dFF')
linkaxes([ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8], 'xy'); 
sgtitle('dFF')

%% Calculate dFF 
baseline_range = [-1.8 -0.8];
baseline_inds = round(double((opts.preStim+baseline_range)).*double(opts.fps));
ROI_mat_dFF = zeros(size(ROI_mat));
for trial_i = 1:size(ROI_mat, 1)
    for roi_i = 1:size(ROI_mat, 2)
        trial_vector = squeeze(ROI_mat(trial_i, roi_i, :))';
        f0 = nanmean(trial_vector(baseline_inds(1)+1:baseline_inds(2)));
        ROI_mat_dFF(trial_i, roi_i, :) = (trial_vector-f0)./f0;
    end
end

%% plot dFF

ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp'};
legend_handle = cell(1, length(ROIs_interest));
for i = 1:length(ROIs_interest)
    legend_handle{2*i-1} = ROIs_interest{i};
    legend_handle{2*i} = '';
end
figure('Name', 'Raw fluorescence ROIs timeseries');
tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), opts.region_acronyms, 'UniformOutput', true));

stimulus = 'visual_and_somatosensory';
outcome = 'H';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax1 = nexttile;
plotMultiROIdFFPanel_fromMat(ax1, opts, ROI_mat_dFF, inds, ROI_inds, 'V+T Hit');
ylabel('dFF')

stimulus = 'visual_and_somatosensory';
outcome = 'M';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax2 = nexttile;
plotMultiROIdFFPanel_fromMat(ax2, opts, ROI_mat_dFF, inds, ROI_inds, 'V+T Miss');
ylabel('dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'H';
else
    outcome = 'FA';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax3 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual Hit');
else
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual FA');
end
ylabel('dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'M';
else
    outcome = 'CR';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax4 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual Miss');
else
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_dFF, inds, ROI_inds, 'Visual CR');
end
ylabel('dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'FA';
else
    outcome = 'H';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax5 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile FA');
else
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile Hit');
end
ylabel('dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'CR';
else
    outcome = 'M';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax6 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile CR');
else
   plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_dFF, inds, ROI_inds, 'Tactile Miss');
end
ylabel('dFF')

stimulus = 'none';
outcome = 'FA';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax7 = nexttile;
plotMultiROIdFFPanel_fromMat(ax7, opts, ROI_mat_dFF, inds, ROI_inds, 'None FA');
ylabel('dFF')

stimulus = 'none';
outcome = 'CR';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax8 = nexttile;
plotMultiROIdFFPanel_fromMat(ax8, opts, ROI_mat_dFF, inds, ROI_inds, 'None CR');
legend(legend_handle);
ylabel('dFF')
linkaxes([ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8], 'xy'); 
sgtitle('dFF')
%% plot dFF z-scored

ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp'};
legend_handle = cell(1, length(ROIs_interest));
for i = 1:length(ROIs_interest)
    legend_handle{2*i-1} = ROIs_interest{i};
    legend_handle{2*i} = '';
end
figure('Name', 'Raw fluorescence ROIs timeseries');
tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), opts.region_acronyms, 'UniformOutput', true));

stimulus = 'visual_and_somatosensory';
outcome = 'H';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax1 = nexttile;
plotMultiROIdFFPanel_fromMat(ax1, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'V+T Hit');
ylabel('z-scored dFF')

stimulus = 'visual_and_somatosensory';
outcome = 'M';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax2 = nexttile;
plotMultiROIdFFPanel_fromMat(ax2, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'V+T Miss');
ylabel('z-scored dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'H';
else
    outcome = 'FA';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax3 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Visual Hit');
else
    plotMultiROIdFFPanel_fromMat(ax3, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Visual FA');
end
ylabel('z-scored dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'M';
else
    outcome = 'CR';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax4 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Visual Miss');
else
    plotMultiROIdFFPanel_fromMat(ax4, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Visual CR');
end
ylabel('z-scored dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'FA';
else
    outcome = 'H';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax5 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Tactile FA');
else
    plotMultiROIdFFPanel_fromMat(ax5, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Tactile Hit');
end
ylabel('z-scored dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'CR';
else
    outcome = 'M';
end
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax6 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Tactile CR');
else
    plotMultiROIdFFPanel_fromMat(ax6, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'Tactile Miss');
end
ylabel('z-scored dFF')

stimulus = 'none';
outcome = 'FA';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax7 = nexttile;
plotMultiROIdFFPanel_fromMat(ax7, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'None FA');
ylabel('z-scored dFF')

stimulus = 'none';
outcome = 'CR';
stim_inds = find(strcmp(opts.stimulus, stimulus));
outcome_inds = find(strcmp(opts.outcome, outcome));
inds = intersect(stim_inds, outcome_inds);
ax8 = nexttile;
plotMultiROIdFFPanel_fromMat(ax8, opts, ROI_mat_dFF_zscored, inds, ROI_inds, 'None CR');
legend(legend_handle);
ylabel('z-scored dFF')
linkaxes([ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8], 'xy'); 
sgtitle('Z-scored dFF')

%% z-score same way as in image space (per condition)
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp'};
legend_handle = cell(1, length(ROIs_interest));
for i = 1:length(ROIs_interest)
    legend_handle{2*i-1} = ROIs_interest{i};
    legend_handle{2*i} = '';
end
figure('Name', 'Raw fluorescence ROIs timeseries');
tiledLayout = tiledlayout(4, 2, 'TileSpacing', 'tight', 'Padding', 'tight');
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), opts.region_acronyms, 'UniformOutput', true));

stimulus = 'visual_and_somatosensory';
outcome = 'H';
vs_hit_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(vs_hit_zscored, 1);
ax1 = nexttile;
plotMultiROIdFFPanel_fromMat(ax1, opts, vs_hit_zscored, inds, ROI_inds, 'V+T Hit');
ylabel('z-scored dFF')

stimulus = 'visual_and_somatosensory';
outcome = 'M';
vs_miss_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(vs_miss_zscored, 1); 
ax2 = nexttile;
plotMultiROIdFFPanel_fromMat(ax2, opts, vs_miss_zscored, inds, ROI_inds, 'V+T Miss');
ylabel('z-scored dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'H';
else
    outcome = 'FA';
end
v_lick_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(v_lick_zscored, 1);
ax3 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax3, opts, v_lick_zscored, inds, ROI_inds, 'Visual Hit');
else
    plotMultiROIdFFPanel_fromMat(ax3, opts, v_lick_zscored, inds, ROI_inds, 'Visual FA');
end
ylabel('z-scored dFF')

stimulus = 'visual';
if strcmp(opts.context, 'visual')
    outcome = 'M';
else
    outcome = 'CR';
end
v_nolick_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(v_nolick_zscored, 1);
ax4 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax4, opts, v_nolick_zscored, inds, ROI_inds, 'Visual Miss');
else
    plotMultiROIdFFPanel_fromMat(ax4, opts, v_nolick_zscored, inds, ROI_inds, 'Visual CR');
end
ylabel('z-scored dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'FA';
else
    outcome = 'H';
end
s_lick_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(s_lick_zscored, 1);
ax5 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax5, opts, s_lick_zscored, inds, ROI_inds, 'Tactile FA');
else
    plotMultiROIdFFPanel_fromMat(ax5, opts, s_lick_zscored, inds, ROI_inds, 'Tactile Hit');
end
ylabel('z-scored dFF')

stimulus = 'somatosensory';
if strcmp(opts.context, 'visual')
    outcome = 'CR';
else
    outcome = 'M';
end
s_nolick_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(s_nolick_zscored);
ax6 = nexttile;
if strcmp(opts.context, 'visual')
    plotMultiROIdFFPanel_fromMat(ax6, opts, s_nolick_zscored, inds, ROI_inds, 'Tactile CR');
else
    plotMultiROIdFFPanel_fromMat(ax6, opts, s_nolick_zscored, inds, ROI_inds, 'Tactile Miss');
end
ylabel('z-scored dFF')

stimulus = 'none';
outcome = 'FA';
none_fa_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(none_fa_zscored, 1);
ax7 = nexttile;
plotMultiROIdFFPanel_fromMat(ax7, opts, none_fa_zscored, inds, ROI_inds, 'None FA');
ylabel('z-scored dFF')

stimulus = 'none';
outcome = 'CR';
none_cr_zscored = z_score_condition(opts, ROI_mat_dFF, stimulus, outcome);
inds = 1:size(none_cr_zscored, 1);
ax8 = nexttile;
plotMultiROIdFFPanel_fromMat(ax8, opts, none_cr_zscored, inds, ROI_inds, 'None CR');
legend(legend_handle);
ylabel('z-scored dFF')
linkaxes([ax1, ax2, ax3, ax4, ax5, ax6, ax7, ax8], 'xy'); 
sgtitle('Z-scored dFF')

%%
function condition_normalized = z_score_condition(opts, roi_mat, stimulus, outcome)
    stim_inds = find(strcmp(opts.stimulus, stimulus));
    outcome_inds = find(strcmp(opts.outcome, outcome));
    inds = intersect(stim_inds, outcome_inds);
    condition_mat = roi_mat(inds, :, :);
    twoD_mat = permute(condition_mat, [2, 1, 3]);
    shapes = size(twoD_mat);
    twoD_mat = reshape(twoD_mat, size(twoD_mat, 1), []);
    condition_normalized = zscore(twoD_mat, 1, 2);
    condition_normalized = reshape(condition_normalized, shapes);
    condition_normalized = permute(condition_normalized, [2, 1, 3]);
end
    
    
    
