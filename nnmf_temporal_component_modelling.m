%% Prepare feature matrix for ridge regression / glm of the nnmf components 

% Frame number of the chopped frames
% chunk_indices;

% Temporal components of NNMF
% H;
component = 13;

% Timings for everything
% opts;

trial_range = 120:320;

frame_interval = single(1/opts.fps);

%% Get all the frame times that were filtered to

all_stim_start_frames = single(arrayfun(@(x) opts.stack_idx{x}(opts.stimStartFrame), 1:length(opts.stack_idx)));
all_stim_frame_times = all_stim_start_frames * single(1/opts.fps);
all_photo_diode_on = round(arrayfun(@(x) opts.trial_timing{x}.photoindicator, 1:length(opts.stack_idx))*opts.fps)                                                                                                   ;
average_offset = mean(all_photo_diode_on - all_stim_frame_times);

frame_times = (single(chunk_indices) * frame_interval) + average_offset;
% figure
% histogram(all_photo_diode_on - all_stim_frame_times);

chunk_stim_start_idx = all_stim_start_frames(trial_range);
n_stim_frames = round(opts.stimDur * opts.fps);

%% Get the licking 

all_licks = cat(2, opts.licks{:});
lick_feat = zeros(length(chunk_indices), 1);
for LL = all_licks
    lick_feat(find(frame_times >= LL, 1, 'first')) = 1;
end

% Smooth with an exponential
alpha = exp(-1/5);
for mm = 2:length(lick_feat)
    lick_feat(mm,1) = alpha*lick_feat(mm-1,1) + (1-alpha)*lick_feat(mm,1);
end

lick_table = lag_feature(lick_feat, 1, 0.5, frame_interval, 'lick');

%% Get the visual stimulus 
vis_feat = zeros(length(chunk_indices), 1);

vis_trials = contains(opts.stimulus, 'visual');
vis_start_idx = chunk_stim_start_idx(vis_trials(trial_range));

for vv = vis_start_idx
    stim_on = find(chunk_indices == vv);
    vis_feat(stim_on:stim_on + n_stim_frames) = 1;
end

vis_table = lag_feature(vis_feat, 1, 0.5, frame_interval, 'vis');
%% Get the tactile stimulus
som_trials = contains(opts.stimulus, 'somatosensory');
som_start_idx = chunk_stim_start_idx(som_trials(trial_range));

som_feat = zeros(length(chunk_indices), 1);
for ss = som_start_idx
    stim_on = find(chunk_indices == ss);
    som_feat(stim_on:stim_on + n_stim_frames) = 1;
end

som_table = lag_feature(som_feat, 1, 0.5, frame_interval, 'som');

%% Get the none trials - they still have half a tactile stimulus
none_trials = contains(opts.stimulus, 'none');
none_start_idx = chunk_stim_start_idx(none_trials(trial_range));

none_feat = zeros(length(chunk_indices), 1);
for nn = none_start_idx
    stim_on = find(chunk_indices == nn);
    none_feat(stim_on:stim_on + n_stim_frames) = 1;
end

none_table = lag_feature(none_feat, 1, 0.5, frame_interval, 'none');

%% Get the reward and punishment times 
% Smooth with an exponential
reward_feat = zeros(length(chunk_indices), 1);
punish_feat = zeros(length(chunk_indices), 1);
for tt = trial_range
    if isfield(opts.trial_timing{tt}, 'reward')
        reward_feat(find(frame_times >= opts.trial_timing{tt}.reward, 1, 'first')) = 1;
    elseif isfield(opts.trial_timing{tt}, 'punishment')
        punish_feat(find(frame_times >= opts.trial_timing{tt}.punishment, 1, 'first')) = 1;
    end
end

reward_table = lag_feature(reward_feat, 1, 0.5, frame_interval, 'reward');
punish_table = lag_feature(punish_feat, 1, 0.5, frame_interval, 'punish');


%% Fuse them all into the full table
full_table = cat(2, lick_table, vis_table, som_table, none_table, reward_table, punish_table);
full_table{:, 'component'} = H(component,:)';

tic
normMdl = fitglm(full_table, 'Distribution','normal');
norm_t = toc;
fprintf('Norm model fitted in %.2f minutes \n', norm_t/60)


figure
tiledlayout(2,1)
axArray(1) = nexttile;
plot(frame_times/60, nnmf_components.H(component,:), 'color', [0.2,0.2,0.2])
title('Temporal - C3')
legend('NNMF component')
box off
axArray(2) = nexttile;
plot(frame_times/60, normMdl.Fitted.Response, 'color', [0.9098    0.6510    0.5020])
legend('Model fit')
box off

linkaxes(axArray, 'x')

figure
plot(frame_times, H(component,:), 'color', [0.2,0.2,0.2])
hold on
plot(frame_times, normMdl.Fitted.Response, 'color', [0.9216    0.4745    0.2314])
legend({'NNMF component','Model fit'})
box off
title('Temporal - C3')
xlim(x_sec)


t_idx = [-520:40:1000]/1000;
% 
figure
% tiledlayout('flow')
feature_list = {'lick', 'vis', 'som', 'none', 'reward', 'punish'};
filter_colours = brewermap(length(feature_list), 'Set2');
row_names = normMdl.Coefficients.Row;
for ff = 1:length(feature_list)
%     axarray(ff) = nexttile;
    coeffs = normMdl.Coefficients{contains(row_names, feature_list{ff}), 'Estimate'};
    plot(t_idx, flip(coeffs), 'Color', filter_colours(ff,:), 'LineWidth',1.5)
    hold on
    
%     title(feature_list{ff})
%     box off
end
xline(0, ':k')
box off
legend(feature_list)
% linkaxes(axarray)

% 
% figure
% tiledlayout('flow')
% nexttile
% plot(b(1:size(lick_table, 2)))

Options = statset('MaxIter', 200, 'Display', 'final');
poissonMdl = fitglm(full_table, 'Distribution','poisson', 'options', Options);

figure
plot(nnmf_components.H(component,:), 'k')
hold on
plot(poissonMdl.Fitted.Response)

figure
tiledlayout(2,1)
axArray(1) = nexttile;
plot(nnmf_components.H(component,:), 'k')
axArray(2) = nexttile;
plot(poissonMdl.Fitted.Response)

linkaxes(axArray)

% t_idx = -1000:40:520;
t_idx = -520:40:1000;
% 
figure
tiledlayout('flow')
feature_list = {'lick', 'vis', 'som', 'none', 'reward', 'punish'};
row_names = poissonMdl.Coefficients.Row;
for ff = 1:length(feature_list)
    axarray(ff) = nexttile;
    coeffs = poissonMdl.Coefficients{contains(row_names, feature_list{ff}), 'Estimate'};
    plot(t_idx, flip(coeffs))
    hold on
    xline(0, ':k')
    title(feature_list{ff})
    box off
end
linkaxes(axarray)

figure
imagesc(poissonMdl.CoefficientCovariance)

%% Define the function to produce lagged versions of the features in the design matrix
function [lag_table] = lag_feature(feature, response_lag, predictive_lag, frame_interval, feat_label)

% Get the number of frames and their offsets into the past in ms - the
% lagged part of the feature should be able to predict neural activity
% that happened after it.
lagFrames = round(response_lag / frame_interval);
offsets = 0:lagFrames;
offsets = flip(offsets);
lagTimes = round((frame_interval*offsets)*1000);

% Set-up the empty array
lag_array = zeros(length(feature), length(offsets));

lag_labels = cell(length(offsets),1);
for oo = 1:length(offsets)
    lag_array(1+offsets(oo):end, oo) = feature(1:end-offsets(oo));
    lag_labels{oo} = sprintf('%s_pre_%d', feat_label, lagTimes(oo));
end

if predictive_lag > 0
    futureFrames = round(predictive_lag / frame_interval);
    futureoffsets = 1:futureFrames;
    futureTimes = round((frame_interval*futureoffsets)*1000);

    futureArray = zeros(length(feature), length(futureoffsets));
    futureLabels = cell(length(futureoffsets),1);
    for oo = 1:length(futureoffsets)
        futureArray(1:end-futureoffsets(oo), oo) = feature(futureoffsets(oo)+1:end);
        futureLabels{oo} = sprintf('%s_post_%d', feat_label, futureTimes(oo));
    end

    lag_table = array2table(cat(2, lag_array, futureArray), 'VariableNames', cat(1, lag_labels, futureLabels));
else
    lag_table = array2table(lag_array, 'VariableNames', lag_labels);
end

end


