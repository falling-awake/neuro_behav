visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', '231213_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG'};
% tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', '240201_MG024_tactile__no_cam_MG'};
tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG'};

passive_sessions = {'231102_MG022_2x_Passive__no_cam_MG', '231102_MG024_2x_Passive__no_cam_MG'};
only_visual_sessions = {'240207_MG025_learningVis__no_cam_MG', '240208_MG025_learningVis__no_cam_MG', '240209_MG025_learningVis__no_cam_MG'};
only_visual_learning = {'240129_MG025_learningVis__no_cam_MG', '240201_MG025_learningVis__no_cam_MG'};

analysis_folder = 'E:\data\analysis';
region_acronyms = load(fullfile(analysis_folder, '240201_MG024_tactile__no_cam_MG', 'registered_map.mat')).region_acronyms;
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp', 'RSPv', 'RSPd'};
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), region_acronyms, 'UniformOutput', true));
%% only visual sessions (no tactile stage involed, performance at chance level)
condition1_mean = zeros(length(only_visual_learning), length(ROI_inds));
condition1_sem = zeros(length(only_visual_learning), length(ROI_inds));

condition2_mean = zeros(length(only_visual_learning), length(ROI_inds));
condition2_sem = zeros(length(only_visual_learning), length(ROI_inds));

condition3_mean = zeros(length(only_visual_learning), length(ROI_inds));
condition3_sem = zeros(length(only_visual_learning), length(ROI_inds));

condition4_mean = zeros(length(only_visual_learning), length(ROI_inds));
condition4_sem = zeros(length(only_visual_learning), length(ROI_inds));
for vis_session_i = 1:length(only_visual_learning)
    opts = load(fullfile(analysis_folder, only_visual_learning{vis_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    try
        ROI_mat = load(fullfile(analysis_folder, only_visual_learning{vis_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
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
    catch
        error('ROI mat not found');
    end
    stimulus = 'visual';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition1_inds = condition1_inds & imaged_active;

    stimulus = 'visual';
    outcome = 'M';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition2_inds = condition2_inds & imaged_active;

    
    stimulus = 'none';
    outcome = 'CR';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition3_inds = condition3_inds & imaged_active;

    
    stimulus = 'none';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition4_inds = condition4_inds & imaged_active;

    
    condition1_dff = squeeze(ROI_mat_dFF(condition1_inds, :, :)); % v hit
    condition2_dff = squeeze(ROI_mat_dFF(condition2_inds, :, :)); % v miss
    condition3_dff = squeeze(ROI_mat_dFF(condition3_inds, :, :)); % none cr
    condition4_dff = squeeze(ROI_mat_dFF(condition4_inds, :, :)); % none fa
    
    [roi_mean_condition1, roi_sem_condition1] = calculateROIstats(opts, ROI_inds, condition1_dff);
    condition1_mean(vis_session_i, :) = roi_mean_condition1;
    condition1_sem(vis_session_i, :) = roi_sem_condition1;
    
    [roi_mean_condition2, roi_sem_condition2] = calculateROIstats(opts, ROI_inds, condition2_dff);
    condition2_mean(vis_session_i, :) = roi_mean_condition2;
    condition2_sem(vis_session_i, :) = roi_sem_condition2;
    
    [roi_mean_condition3, roi_sem_condition3] = calculateROIstats(opts, ROI_inds, condition3_dff);
    condition3_mean(vis_session_i, :) = roi_mean_condition3; 
    condition3_sem(vis_session_i, :) = roi_sem_condition3; 
    
    [roi_mean_condition4, roi_sem_condition4] = calculateROIstats(opts, ROI_inds, condition4_dff);
    condition4_mean(vis_session_i, :) = roi_mean_condition4;
    condition4_sem(vis_session_i, :) = roi_sem_condition4;
end
%% only visual sessions (no tactile stage involed, performance at chance level)
figure('Name', 'Learning Visual context (no tactile stage, chance level performance)');
colors = lines(length(only_visual_learning));
h = zeros(length(only_visual_learning), 1);
tiledlayout(2,2,'TileSpacing', 'tight', 'Padding', 'tight');
mean_resp = mean(condition1_mean);
[mean_sorted, idx] = sort(mean_resp);
condition1_mean = condition1_mean(:, idx);
ax1 = nexttile;
for vis_session_i = 1:length(only_visual_learning)
    for roi = 1:length(ROI_inds)
        plot(roi, condition1_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition1_mean(vis_session_i, roi), condition1_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
    h(vis_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(vis_session_i,:), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, only_visual_learning, 'Location', 'Best');
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1])
title('Visual Hit')


ax2 = nexttile;
mean_resp = mean(condition2_mean);
[mean_sorted, idx] = sort(mean_resp);
condition2_mean = condition2_mean(:, idx);
for vis_session_i = 1:length(only_visual_learning)
    for roi = 1:length(ROI_inds)
        plot(roi, condition2_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition2_mean(vis_session_i, roi), condition2_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Visual Miss')

ax3 = nexttile;
mean_resp = mean(condition3_mean);
[mean_sorted, idx] = sort(mean_resp);
condition3_mean = condition3_mean(:, idx);
for vis_session_i = 1:length(only_visual_learning)
    for roi = 1:length(ROI_inds)
        plot(roi, condition3_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition3_mean(vis_session_i, roi), condition3_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('None CR')

ax4 = nexttile;
mean_resp = mean(condition4_mean);
[mean_sorted, idx] = sort(mean_resp);
condition4_mean = condition4_mean(:, idx);
for vis_session_i = 1:length(only_visual_learning)
    for roi = 1:length(ROI_inds)
        plot(roi, condition4_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition4_mean(vis_session_i, roi), condition4_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('None FA')
linkaxes([ax1 ax2 ax3 ax4], 'y')
%% only visual sessions (no tactile stage involed)
condition1_mean = zeros(length(only_visual_sessions), length(ROI_inds));
condition1_sem = zeros(length(only_visual_sessions), length(ROI_inds));

condition2_mean = zeros(length(only_visual_sessions), length(ROI_inds));
condition2_sem = zeros(length(only_visual_sessions), length(ROI_inds));

condition3_mean = zeros(length(only_visual_sessions), length(ROI_inds));
condition3_sem = zeros(length(only_visual_sessions), length(ROI_inds));

condition4_mean = zeros(length(only_visual_sessions), length(ROI_inds));
condition4_sem = zeros(length(only_visual_sessions), length(ROI_inds));
for vis_session_i = 1:length(only_visual_sessions)
    opts = load(fullfile(analysis_folder, only_visual_sessions{vis_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    try
        ROI_mat = load(fullfile(analysis_folder, only_visual_sessions{vis_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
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
    catch
        error('ROI mat not found');
    end
    stimulus = 'visual';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition1_inds = condition1_inds & imaged_active;

    stimulus = 'visual';
    outcome = 'M';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition2_inds = condition2_inds & imaged_active;

    
    stimulus = 'none';
    outcome = 'CR';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition3_inds = condition3_inds & imaged_active;

    
    stimulus = 'none';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    imaged_active = logical(opts.imaged) & logical(opts.activeTrials);
    condition4_inds = condition4_inds & imaged_active;

    
    condition1_dff = squeeze(ROI_mat_dFF(condition1_inds, :, :)); % v hit
    condition2_dff = squeeze(ROI_mat_dFF(condition2_inds, :, :)); % v miss
    condition3_dff = squeeze(ROI_mat_dFF(condition3_inds, :, :)); % none cr
    condition4_dff = squeeze(ROI_mat_dFF(condition4_inds, :, :)); % none fa
    
    [roi_mean_condition1, roi_sem_condition1] = calculateROIstats(opts, ROI_inds, condition1_dff);
    condition1_mean(vis_session_i, :) = roi_mean_condition1;
    condition1_sem(vis_session_i, :) = roi_sem_condition1;
    
    [roi_mean_condition2, roi_sem_condition2] = calculateROIstats(opts, ROI_inds, condition2_dff);
    condition2_mean(vis_session_i, :) = roi_mean_condition2;
    condition2_sem(vis_session_i, :) = roi_sem_condition2;
    
    [roi_mean_condition3, roi_sem_condition3] = calculateROIstats(opts, ROI_inds, condition3_dff);
    condition3_mean(vis_session_i, :) = roi_mean_condition3; 
    condition3_sem(vis_session_i, :) = roi_sem_condition3; 
    
    [roi_mean_condition4, roi_sem_condition4] = calculateROIstats(opts, ROI_inds, condition4_dff);
    condition4_mean(vis_session_i, :) = roi_mean_condition4;
    condition4_sem(vis_session_i, :) = roi_sem_condition4;
end

%%
figure('Name', 'Learning Visual context (no tactile stage, expert)');
colors = lines(length(only_visual_sessions));
h = zeros(length(only_visual_sessions), 1);
tiledlayout(2,2,'TileSpacing', 'tight', 'Padding', 'tight');
mean_resp = mean(condition1_mean);
[mean_sorted, idx] = sort(mean_resp);
condition1_mean = condition1_mean(:, idx);
ax1 = nexttile;
for vis_session_i = 1:length(only_visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition1_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition1_mean(vis_session_i, roi), condition1_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
    h(vis_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(vis_session_i,:), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, only_visual_sessions, 'Location', 'Best');
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1])
title('Visual Hit')


ax2 = nexttile;
mean_resp = mean(condition2_mean);
[mean_sorted, idx] = sort(mean_resp);
condition2_mean = condition2_mean(:, idx);
for vis_session_i = 1:length(only_visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition2_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition2_mean(vis_session_i, roi), condition2_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Visual Miss')

ax3 = nexttile;
mean_resp = mean(condition3_mean);
[mean_sorted, idx] = sort(mean_resp);
condition3_mean = condition3_mean(:, idx);
for vis_session_i = 1:length(only_visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition3_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition3_mean(vis_session_i, roi), condition3_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('None CR')

ax4 = nexttile;
mean_resp = mean(condition4_mean);
[mean_sorted, idx] = sort(mean_resp);
condition4_mean = condition4_mean(:, idx);
for vis_session_i = 1:length(only_visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition4_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition4_mean(vis_session_i, roi), condition4_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('None FA')
linkaxes([ax1 ax2 ax3 ax4], 'y')

%%
% load selected visual sessions and compute dFF
condition1_mean = zeros(length(visual_sessions), length(ROI_inds));
condition1_sem = zeros(length(visual_sessions), length(ROI_inds));

condition2_mean = zeros(length(visual_sessions), length(ROI_inds));
condition2_sem = zeros(length(visual_sessions), length(ROI_inds));

condition3_mean = zeros(length(visual_sessions), length(ROI_inds));
condition3_sem = zeros(length(visual_sessions), length(ROI_inds));

condition4_mean = zeros(length(visual_sessions), length(ROI_inds));
condition4_sem = zeros(length(visual_sessions), length(ROI_inds));
for vis_session_i = 1:length(visual_sessions)
    opts = load(fullfile(analysis_folder, visual_sessions{vis_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    try
        ROI_mat = load(fullfile(analysis_folder, visual_sessions{vis_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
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
    catch
        error('ROI mat not found');
    end
    stimulus = 'visual_and_somatosensory';
    outcome = 'M';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;

    stimulus = 'visual';
    outcome = 'M';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'somatosensory';
    outcome = 'CR';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'none';
    outcome = 'CR';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    
    condition1_dff = squeeze(ROI_mat_dFF(condition1_inds, :, :)); % vs hit
    condition2_dff = squeeze(ROI_mat_dFF(condition2_inds, :, :)); % v hit
    condition3_dff = squeeze(ROI_mat_dFF(condition3_inds, :, :)); % s fa
    condition4_dff = squeeze(ROI_mat_dFF(condition4_inds, :, :)); % none fa
    
    [roi_mean_condition1, roi_sem_condition1] = calculateROIstats(opts, ROI_inds, condition1_dff);
    condition1_mean(vis_session_i, :) = roi_mean_condition1;
    condition1_sem(vis_session_i, :) = roi_sem_condition1;
    
    [roi_mean_condition2, roi_sem_condition2] = calculateROIstats(opts, ROI_inds, condition2_dff);
    condition2_mean(vis_session_i, :) = roi_mean_condition2;
    condition2_sem(vis_session_i, :) = roi_sem_condition2;
    
    [roi_mean_condition3, roi_sem_condition3] = calculateROIstats(opts, ROI_inds, condition3_dff);
    condition3_mean(vis_session_i, :) = roi_mean_condition3; 
    condition3_sem(vis_session_i, :) = roi_sem_condition3; 
    
    [roi_mean_condition4, roi_sem_condition4] = calculateROIstats(opts, ROI_inds, condition4_dff);
    condition4_mean(vis_session_i, :) = roi_mean_condition4;
    condition4_sem(vis_session_i, :) = roi_sem_condition4;
end

%%
figure('Name', 'Visual context');
colors = parula(length(visual_sessions));
h = zeros(length(visual_sessions), 1);
tiledlayout(2,2,'TileSpacing', 'tight', 'Padding', 'tight');
mean_resp = mean(condition1_mean);
[mean_sorted, idx] = sort(mean_resp);
condition1_mean = condition1_mean(:, idx);
ax1 = nexttile;
for vis_session_i = 1:length(visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition1_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition1_mean(vis_session_i, roi), condition1_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
    h(vis_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(vis_session_i,:), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, visual_sessions, 'Location', 'Best');
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1])
title('Visual + Tactile Hit')


ax2 = nexttile;
mean_resp = mean(condition2_mean);
[mean_sorted, idx] = sort(mean_resp);
condition2_mean = condition2_mean(:, idx);
for vis_session_i = 1:length(visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition2_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition2_mean(vis_session_i, roi), condition2_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Visual Hit')

ax3 = nexttile;
mean_resp = mean(condition3_mean);
[mean_sorted, idx] = sort(mean_resp);
condition3_mean = condition3_mean(:, idx);
for vis_session_i = 1:length(visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition3_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition3_mean(vis_session_i, roi), condition3_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Tactile FA')

ax4 = nexttile;
mean_resp = mean(condition4_mean);
[mean_sorted, idx] = sort(mean_resp);
condition4_mean = condition4_mean(:, idx);
for vis_session_i = 1:length(visual_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition4_mean(vis_session_i, roi), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition4_mean(vis_session_i, roi), condition4_sem(vis_session_i, roi), 'Color', colors(vis_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('None FA')
linkaxes([ax1 ax2 ax3 ax4], 'y')
%%
condition1_mean = zeros(length(tactile_sessions), length(ROI_inds));
condition1_sem = zeros(length(tactile_sessions), length(ROI_inds));

condition2_mean = zeros(length(tactile_sessions), length(ROI_inds));
condition2_sem = zeros(length(tactile_sessions), length(ROI_inds));

condition3_mean = zeros(length(tactile_sessions), length(ROI_inds));
condition3_sem = zeros(length(tactile_sessions), length(ROI_inds));

condition4_mean = zeros(length(tactile_sessions), length(ROI_inds));
condition4_sem = zeros(length(tactile_sessions), length(ROI_inds));
tiledlayout(4,1,'TileSpacing', 'tight', 'Padding', 'tight');
for tact_session_i = 1:length(tactile_sessions)
    opts = load(fullfile(analysis_folder, tactile_sessions{tact_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    
    if strcmp(tactile_sessions{tact_session_i}, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
        opts = cutSession(opts, 450);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240124_MG024_tactile__no_cam_MG')
        opts = cutSession(opts, 300);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240125_MG024_tactile__no_cam_MG')
        opts = cutSession(opts, 350);
    end
    if strcmp(tactile_sessions{tact_session_i}, '240126_MG024_tactile__no_cam_MG')
        opts = cutSession(opts, 300);
    end
    try
        ROI_mat = load(fullfile(analysis_folder, tactile_sessions{tact_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
        if strcmp(tactile_sessions{tact_session_i}, '240201_MG024_tactile__no_cam_MG') % special cases, make a function for this!
            ROI_mat = ROI_mat(1:450,:,:);
        end
        if strcmp(tactile_sessions{tact_session_i}, '240124_MG024_tactile__no_cam_MG')
            ROI_mat = ROI_mat(1:300, :, :);
        end
        if strcmp(tactile_sessions{tact_session_i}, '240125_MG024_tactile__no_cam_MG')
            ROI_mat = ROI_mat(1:350, :, :);
        end
        if strcmp(tactile_sessions{tact_session_i}, '240126_MG024_tactile__no_cam_MG')
            ROI_mat = ROI_mat(1:300, :, :);
        end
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
    catch
        error('ROI mat not found');
    end
    
    stimulus = 'visual_and_somatosensory';
    outcome = 'M';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;

    stimulus = 'visual';
    outcome = 'CR';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'somatosensory';
    outcome = 'M';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'none';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    
    condition1_dff = squeeze(ROI_mat_dFF(condition1_inds, :, :)); % vs hit
    condition2_dff = squeeze(ROI_mat_dFF(condition2_inds, :, :)); % v hit
    condition3_dff = squeeze(ROI_mat_dFF(condition3_inds, :, :)); % s fa
    condition4_dff = squeeze(ROI_mat_dFF(condition4_inds, :, :)); % none fa
    
    [roi_mean_condition1, roi_sem_condition1] = calculateROIstats(opts, ROI_inds, condition1_dff);
    condition1_mean(tact_session_i, :) = roi_mean_condition1;
    condition1_sem(tact_session_i, :) = roi_sem_condition1;
    
    [roi_mean_condition2, roi_sem_condition2] = calculateROIstats(opts, ROI_inds, condition2_dff);
    condition2_mean(tact_session_i, :) = roi_mean_condition2;
    condition2_sem(tact_session_i, :) = roi_sem_condition2;
    
    [roi_mean_condition3, roi_sem_condition3] = calculateROIstats(opts, ROI_inds, condition3_dff);
    condition3_mean(tact_session_i, :) = roi_mean_condition3; 
    condition3_sem(tact_session_i, :) = roi_sem_condition3; 
    
    [roi_mean_condition4, roi_sem_condition4] = calculateROIstats(opts, ROI_inds, condition4_dff);
    condition4_mean(tact_session_i, :) = roi_mean_condition4;
    condition4_sem(tact_session_i, :) = roi_sem_condition4;
end
%%
figure('Name', 'Tactile context');
colors = parula(length(tactile_sessions));
h = zeros(length(tactile_sessions), 1);
mean_resp = mean(condition1_mean);
[mean_sorted, idx] = sort(mean_resp);
condition1_mean = condition1_mean(:, idx);
tiledlayout(2,2,'TileSpacing', 'tight', 'Padding', 'tight');
ax1 = nexttile;
for tact_session_i = 1:length(tactile_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition1_mean(tact_session_i, roi), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition1_mean(tact_session_i, roi), condition1_sem(tact_session_i, roi), 'Color', colors(tact_session_i, :), 'LineWidth', 2);
    end
    h(tact_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(tact_session_i,:), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, tactile_sessions, 'Location', 'Best');
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Visual + Tactile Hit')


ax2 = nexttile;
mean_resp = mean(condition2_mean);
[mean_sorted, idx] = sort(mean_resp);
condition2_mean = condition2_mean(:, idx);

for tact_session_i = 1:length(tactile_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition2_mean(tact_session_i, roi), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition2_mean(tact_session_i, roi), condition2_sem(tact_session_i, roi), 'Color', colors(tact_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Visual FA')

ax3 = nexttile;
mean_resp = mean(condition3_mean);
[mean_sorted, idx] = sort(mean_resp);
condition3_mean = condition3_mean(:, idx);
for tact_session_i = 1:length(tactile_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition3_mean(tact_session_i, roi), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition3_mean(tact_session_i, roi), condition3_sem(tact_session_i, roi), 'Color', colors(tact_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Tactile Hit')

ax4 = nexttile;
mean_resp = mean(condition4_mean);
[mean_sorted, idx] = sort(mean_resp);
condition4_mean = condition4_mean(:, idx);
for tact_session_i = 1:length(tactile_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition4_mean(tact_session_i, roi), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition4_mean(tact_session_i, roi), condition4_sem(tact_session_i, roi), 'Color', colors(tact_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('None FA')
linkaxes([ax1 ax2 ax3 ax4], 'y')
%%
condition1_mean = zeros(length(passive_sessions), length(ROI_inds));
condition1_sem = zeros(length(passive_sessions), length(ROI_inds));

condition2_mean = zeros(length(passive_sessions), length(ROI_inds));
condition2_sem = zeros(length(passive_sessions), length(ROI_inds));

condition3_mean = zeros(length(passive_sessions), length(ROI_inds));
condition3_sem = zeros(length(passive_sessions), length(ROI_inds));

condition4_mean = zeros(length(passive_sessions), length(ROI_inds));
condition4_sem = zeros(length(passive_sessions), length(ROI_inds));
tiledlayout(4,1,'TileSpacing', 'tight', 'Padding', 'tight');
for pass_session_i = 1:length(passive_sessions)
    opts = load(fullfile(analysis_folder, passive_sessions{pass_session_i}, '\behaviour_imaging_synched.mat'));
    opts.N_TRIALS = length(opts.stimulus);
    opts.trials = cell(1, opts.N_TRIALS);
    opts.imgSize = [512,512];
    opts = getPreStim(opts);
    opts = getStimDuration(opts);
    opts = getActiveTrials(opts, 20); % window_size = 20
    opts.region_acronyms = region_acronyms;
    try
        opts.fps = double(opts.fps);
    catch
        opts.fps = double(25);
    end
    opts.stimStartFrame = round(opts.preStim*opts.fps);
    
    try
        ROI_mat = load(fullfile(analysis_folder, passive_sessions{pass_session_i}, 'ROI_mat.mat'));
        field = fieldnames(ROI_mat);
        ROI_mat = ROI_mat.(field{1});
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
    catch
        error('ROI mat not found');
    end
    
    stimulus = 'visual_and_somatosensory';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    condition1_inds = stimulus_inds;

    stimulus = 'visual';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    condition2_inds = stimulus_inds;
    
    stimulus = 'somatosensory';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    condition3_inds = stimulus_inds;
    
    stimulus = 'none';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    condition4_inds = stimulus_inds;
    
    condition1_dff = squeeze(ROI_mat_dFF(condition1_inds, :, :)); % vs hit
    condition2_dff = squeeze(ROI_mat_dFF(condition2_inds, :, :)); % v hit
    condition3_dff = squeeze(ROI_mat_dFF(condition3_inds, :, :)); % s fa
    condition4_dff = squeeze(ROI_mat_dFF(condition4_inds, :, :)); % none fa
    
    [roi_mean_condition1, roi_sem_condition1] = calculateROIstats(opts, ROI_inds, condition1_dff);
    condition1_mean(pass_session_i, :) = roi_mean_condition1;
    condition1_sem(pass_session_i, :) = roi_sem_condition1;
    
    [roi_mean_condition2, roi_sem_condition2] = calculateROIstats(opts, ROI_inds, condition2_dff);
    condition2_mean(pass_session_i, :) = roi_mean_condition2;
    condition2_sem(pass_session_i, :) = roi_sem_condition2;
    
    [roi_mean_condition3, roi_sem_condition3] = calculateROIstats(opts, ROI_inds, condition3_dff);
    condition3_mean(pass_session_i, :) = roi_mean_condition3; 
    condition3_sem(pass_session_i, :) = roi_sem_condition3; 
    
    [roi_mean_condition4, roi_sem_condition4] = calculateROIstats(opts, ROI_inds, condition4_dff);
    condition4_mean(pass_session_i, :) = roi_mean_condition4;
    condition4_sem(pass_session_i, :) = roi_sem_condition4;
end
%%
figure('Name', 'Passive context');
colors = lines(length(passive_sessions));
h = zeros(length(passive_sessions), 1);
mean_resp = mean(condition1_mean);
[mean_sorted, idx] = sort(mean_resp);
condition1_mean = condition1_mean(:, idx);
tiledlayout(2,2,'TileSpacing', 'tight', 'Padding', 'tight');
ax1 = nexttile;
for pass_session_i = 1:length(passive_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition1_mean(pass_session_i, roi), 'o', 'MarkerEdgeColor', colors(pass_session_i, :), 'MarkerFaceColor', colors(pass_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition1_mean(pass_session_i, roi), condition1_sem(pass_session_i, roi), 'Color', colors(pass_session_i, :), 'LineWidth', 2);
    end
    h(pass_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(pass_session_i,:), 'MarkerFaceColor', colors(pass_session_i, :), 'MarkerSize', 8);
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
hold off
legend(h, passive_sessions, 'Location', 'Best');
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Visual + Tactile')


ax2 = nexttile;
mean_resp = mean(condition2_mean);
[mean_sorted, idx] = sort(mean_resp);
condition2_mean = condition2_mean(:, idx);

for pass_session_i = 1:length(passive_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition2_mean(pass_session_i, roi), 'o', 'MarkerEdgeColor', colors(pass_session_i, :), 'MarkerFaceColor', colors(pass_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition2_mean(pass_session_i, roi), condition2_sem(pass_session_i, roi), 'Color', colors(pass_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Visual')

ax3 = nexttile;
mean_resp = mean(condition3_mean);
[mean_sorted, idx] = sort(mean_resp);
condition3_mean = condition3_mean(:, idx);
for tact_session_i = 1:length(passive_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition3_mean(tact_session_i, roi), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition3_mean(tact_session_i, roi), condition3_sem(tact_session_i, roi), 'Color', colors(tact_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('Tactile')

ax4 = nexttile;
mean_resp = mean(condition4_mean);
[mean_sorted, idx] = sort(mean_resp);
condition4_mean = condition4_mean(:, idx);
for tact_session_i = 1:length(passive_sessions)
    for roi = 1:length(ROI_inds)
        plot(roi, condition4_mean(tact_session_i, roi), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(roi, condition4_mean(tact_session_i, roi), condition4_sem(tact_session_i, roi), 'Color', colors(tact_session_i, :), 'LineWidth', 2);
    end
end
plot(mean_sorted, '-ko', 'MarkerFaceColor', 'k')
ylabel('Time to peak from stimulus onset (s)')
xticks(1:length(ROI_inds));
x_labels = region_acronyms(ROI_inds);
x_labels = x_labels(idx);
xticklabels(x_labels);
pbaspect([1 1 1]);
title('None')
linkaxes([ax1 ax2 ax3 ax4], 'y')












