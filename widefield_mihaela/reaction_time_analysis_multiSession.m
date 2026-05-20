visual_sessions = {'231211_MG022_smooth_monocular__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG', '231213_MG022_smooth_monocular__no_cam_MG', '231219_MG024_smooth_monocular__no_cam_MG', '240111_MG024__no_cam_MG', '240112_MG024__no_cam_MG'};
% tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG', '240201_MG024_tactile__no_cam_MG'};
tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240111_MG022_tactile__no_cam_MG', '240117_MG022_tactile__no_cam_MG', '240123_MG024_tactile__no_cam_MG','240124_MG024_tactile__no_cam_MG','240125_MG024_tactile__no_cam_MG', '240129_MG024_tactile__no_cam_MG', '240131_MG024_tactile__no_cam_MG'};

analysis_folder = 'E:\data\analysis';
region_acronyms = load(fullfile(analysis_folder, '240201_MG024_tactile__no_cam_MG', 'registered_map.mat')).region_acronyms;
ROIs_interest = {'VISp', 'VISam', 'VISpm', 'VISa', 'VISrl', 'VISal', 'VISl', 'SSp-bfd', 'SSp-ll', 'SSp-ul', 'SSp-n', 'SSp-m', 'MOp', 'RSPv', 'RSPd'};
ROI_inds = find(cellfun(@(c) any(strcmp(c, ROIs_interest)), region_acronyms, 'UniformOutput', true));
%%

% load selected visual sessions and compute dFF

detection_time_mean_visual = zeros(length(visual_sessions), 4);
detection_time_sem_visual = zeros(length(visual_sessions), 4);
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
        photoindicator_values = cellfun(@(x) x.photoindicator, opts.trial_timing, 'UniformOutput', true);
    catch
        photoindicator_values = cellfun(@(x) x.sending_stim, opts.trial_timing, 'UniformOutput', true);
    end

    % first lick within stimulus presentation period
    detection_times = cellfun(@(licks_cell, pi_value) ...
        min([NaN, licks_cell(licks_cell - pi_value >= 0 & licks_cell - pi_value <= 2) - pi_value]), ...
        opts.licks, num2cell(photoindicator_values), 'UniformOutput', true);
    % first lick within response window
    response_times = cellfun(@(licks_cell, pi_value) ...
        min([NaN, licks_cell(licks_cell - pi_value >= 2 & licks_cell - pi_value <= 4) - pi_value]), ...
        opts.licks, num2cell(photoindicator_values), 'UniformOutput', true);
    
    % work with detection times for hits and false alarms
    % store mean and std per animal
    disp('debug')
    
    stimulus = 'visual_and_somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;

    stimulus = 'visual';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'somatosensory';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'none';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    
    tmp = detection_times(condition1_inds);
    detection_time_mean_visual(vis_session_i, 1) = mean(tmp(~isnan(tmp)));
    detection_time_sem_visual(vis_session_i, 1) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
    
    tmp = detection_times(condition2_inds);
    detection_time_mean_visual(vis_session_i, 2) = mean(tmp(~isnan(tmp)));
    detection_time_sem_visual(vis_session_i, 2) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
    
    tmp = detection_times(condition3_inds);
    detection_time_mean_visual(vis_session_i, 3) = mean(tmp(~isnan(tmp)));
    detection_time_sem_visual(vis_session_i, 3) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
    
    tmp = detection_times(condition4_inds);
    detection_time_mean_visual(vis_session_i, 4) = mean(tmp(~isnan(tmp)));
    detection_time_sem_visual(vis_session_i, 4) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
end
%%

detection_time_mean_tactile = zeros(length(tactile_sessions), 4);
detection_time_sem_tactile = zeros(length(tactile_sessions), 4);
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
    try
        photoindicator_values = cellfun(@(x) x.photoindicator, opts.trial_timing, 'UniformOutput', true);
    catch
        photoindicator_values = cellfun(@(x) x.sending_stim, opts.trial_timing, 'UniformOutput', true);
    end

    % first lick within stimulus presentation period
    detection_times = cellfun(@(licks_cell, pi_value) ...
        min([NaN, licks_cell(licks_cell - pi_value >= 0 & licks_cell - pi_value <= 2) - pi_value]), ...
        opts.licks, num2cell(photoindicator_values), 'UniformOutput', true);
    % first lick within response window
    response_times = cellfun(@(licks_cell, pi_value) ...
        min([NaN, licks_cell(licks_cell - pi_value >= 2 & licks_cell - pi_value <= 4) - pi_value]), ...
        opts.licks, num2cell(photoindicator_values), 'UniformOutput', true);
    
    % work with detection times for hits and false alarms
    % store mean and std per animal
    disp('debug')
    
    stimulus = 'visual_and_somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition1_inds = stimulus_inds & outcome_inds;

    stimulus = 'visual';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition2_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'somatosensory';
    outcome = 'H';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition3_inds = stimulus_inds & outcome_inds;
    
    stimulus = 'none';
    outcome = 'FA';
    stimulus_inds = logical(strcmp(opts.stimulus, stimulus));
    outcome_inds = logical(strcmp(opts.outcome, outcome));
    condition4_inds = stimulus_inds & outcome_inds;
    
    tmp = detection_times(condition1_inds);
    detection_time_mean_tactile(tact_session_i, 1) = mean(tmp(~isnan(tmp)));
    detection_time_sem_tactile(tact_session_i, 1) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
    
    tmp = detection_times(condition2_inds);
    detection_time_mean_tactile(tact_session_i, 2) = mean(tmp(~isnan(tmp)));
    detection_time_sem_tactile(tact_session_i, 2) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
    
    tmp = detection_times(condition3_inds);
    detection_time_mean_tactile(tact_session_i, 3) = mean(tmp(~isnan(tmp)));
    detection_time_sem_tactile(tact_session_i, 3) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
    
    tmp = detection_times(condition4_inds);
    detection_time_mean_tactile(tact_session_i, 4) = mean(tmp(~isnan(tmp)));
    detection_time_sem_tactile(tact_session_i, 4) = std(tmp(~isnan(tmp)))/sqrt(length(tmp(~isnan(tmp))));
end
%%

figure('Name', 'Detection time (median)');
% tiledlayout(1,2,'TileSpacing', 'tight', 'Padding', 'tight');
colors = lines(length(visual_sessions));
ax1 = subplot(1, 2, 1);
h = zeros(length(visual_sessions), 1);
mean_resp = mean(detection_time_mean_visual);
% [mean_sorted, idx] = sort(mean_resp, 'descend');
% condition_mean_tactile = condition_mean_tactile(:, idx);
for vis_session_i = 1:length(visual_sessions)
    for condition_i = 1:4
        plot(condition_i, detection_time_mean_visual(vis_session_i, condition_i), 'o', 'MarkerEdgeColor', colors(vis_session_i, :), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(condition_i, detection_time_mean_visual(vis_session_i, condition_i), detection_time_sem_visual(vis_session_i, condition_i), 'Color', colors(vis_session_i, :), 'LineWidth', 1);
    end
    h(vis_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(vis_session_i,:), 'MarkerFaceColor', colors(vis_session_i, :), 'MarkerSize', 8);
    plot(detection_time_mean_visual(vis_session_i, :), 'LineStyle', '-', 'Color', colors(vis_session_i, :), 'LineWidth', 2); 
end
plot(mean_resp, '-ko', 'MarkerFaceColor', 'k', 'LineWidth', 3);
hold off
legend(h, visual_sessions, 'Location', 'best', 'FontSize', 12);
ylabel('Detection time (s)')
xticks(1:length(ROI_inds));
x_labels = {'Visual + Tactile Hit', 'Visual Hit', 'Tactile Fa', 'None FA'};
xticklabels(x_labels);
ax1.XAxis.FontSize = 14;
ax1.YAxis.FontSize = 14;
pbaspect([1 1 1])
title('Visual context', 'FontSize', 16)

ax2 = subplot(1,2,2);
colors = lines(length(tactile_sessions));
h = zeros(length(tactile_sessions), 1);
mean_resp = mean(detection_time_mean_tactile);
% [mean_sorted, idx] = sort(mean_resp, 'descend');
% condition_mean_tactile = condition_mean_tactile(:, idx);
for tact_session_i = 1:length(tactile_sessions)
    for condition_i = 1:4
        plot(condition_i, detection_time_mean_tactile(tact_session_i, condition_i), 'o', 'MarkerEdgeColor', colors(tact_session_i, :), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 6);
        hold on
        errorbar(condition_i, detection_time_mean_tactile(tact_session_i, condition_i), detection_time_sem_tactile(tact_session_i, condition_i), 'Color', colors(tact_session_i, :), 'LineWidth', 1);
    end
    h(tact_session_i) = plot(NaN, NaN, 'o', 'MarkerEdgeColor', colors(tact_session_i,:), 'MarkerFaceColor', colors(tact_session_i, :), 'MarkerSize', 8);
    plot(detection_time_mean_tactile(tact_session_i, :), 'LineStyle', '-', 'Color', colors(tact_session_i, :), 'LineWidth', 2); 
end
plot(mean_resp, '-ko', 'MarkerFaceColor', 'k', 'LineWidth', 3);
hold off
legend(h, tactile_sessions, 'Location', 'best', 'FontSize', 12);
ylabel('Detection time (s)')
xticks(1:length(ROI_inds));
x_labels = {'Visual + Tactile Hit', 'Visual FA', 'Tactile Hit', 'None FA'};
xticklabels(x_labels);
ax2.XAxis.FontSize = 14;
ax2.YAxis.FontSize = 14;
pbaspect([1 1 1])
title('Tactile context', 'FontSize', 16)
sgtitle('Mean Detection time: time from stimulus onset to first lick within 2s period', 'FontSize', 20);
linkaxes([ax1 ax2], 'y');