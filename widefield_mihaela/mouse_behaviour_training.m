path_to_dataframes = 'E:\data\user\Mihaela\behaviour_data';
cd(path_to_dataframes)
data_files = dir('*.csv');
%% data is distributed in 4 csv files
imaging1 = readtable(data_files(1).name);
imaging2 = readtable(data_files(2).name);
behaviour1 = readtable(data_files(3).name);
behaviour2 = readtable(data_files(4).name);
%% find intersecting columns, remove the unique ones and merge into megatable
i1 = imaging1.Properties.VariableNames;
i2 = imaging2.Properties.VariableNames;
b1 = behaviour1.Properties.VariableNames;
b2 = behaviour2.Properties.VariableNames;

i = intersect(i1,i2); % some csv files have more columns than other, work with the intersection
b = intersect(b1,b2);

intersection = intersect(i,b);
imaging1 = imaging1(:, ismember(imaging1.Properties.VariableNames, intersection));
imaging2 = imaging2(:, ismember(imaging2.Properties.VariableNames, intersection));
behaviour1 = behaviour1(:, ismember(behaviour1.Properties.VariableNames, intersection));
behaviour2 = behaviour2(:, ismember(behaviour2.Properties.VariableNames, intersection));
imaging1.session = [];
imaging2.session = [];
behaviour2.session = [];
behaviour1.session = [];
%% merge, correct typo in animal ID, filter
mouse_database = [behaviour1;behaviour2;imaging1;imaging2];
mouse_database.date = string(mouse_database.date);
mouse_database.date = datetime(mouse_database.date, 'InputFormat', 'yyMMdd');
mouse_database = sortrows(mouse_database, 'date');
mouse_database.animal(strcmp(mouse_database.animal, 'MG003')) = {'MP003'};
animals = mouse_database.animal;
% Create masks for what you want to exclude
exclude_AD = strncmp(animals, 'AD', 2);                         % starts with 'AD'
exclude_YA023 = strcmp(animals, 'YA023');
exclude_YA024 = strcmp(animals, 'YA024');
exclude_MG026 = strcmp(animals, 'MG026'); % never learned

exclude_waterTest = strcmp(animals, 'waterTest');

% Combine all exclusion conditions
exclude_mask = exclude_AD | exclude_YA023 | exclude_YA024 |exclude_MG026 | exclude_waterTest;

% Filter the table to keep only rows NOT in the exclusion list
mouse_database = mouse_database(~exclude_mask, :);
mouse_database.animal = regexprep(mouse_database.animal, '^MG00(\d\d)$', 'MG0$1');
%% protocol correction
date = datetime('240709', 'InputFormat', 'yyMMdd');
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG037')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG041')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG042')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MP003')));
mouse_database(idx, :).protocol = {'allStim_learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG030')));
mouse_database(idx, :).protocol = {'allStim_learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG033')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG034')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG035')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};

date = datetime('240711', 'InputFormat', 'yyMMdd');
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG037')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG041')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
% idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG026')));
% mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MP003')));
mouse_database(idx, :).protocol = {'allStim_learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG030')));
mouse_database(idx, :).protocol = {'allStim_learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG033')));
mouse_database(idx, :).protocol = {'learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG034')));
mouse_database(idx, :).protocol = {'allStim_learnCR_visual_400trials'};
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG035')));
mouse_database(idx, :).protocol = {'allStim_learnCR_visual_400trials'};

date = datetime('240816', 'InputFormat', 'yyMMdd');
idx = intersect(find(mouse_database.date == date), find(strcmp(mouse_database.animal, 'MG037')));
mouse_database(idx, :).protocol = {'allStim_visual_smooth_monocular_400trials'};

%% new batch
% mice_interest = {'MG022', 'MG024', 'MG014', 'MG016', 'MG017', 'MG018', 'MG025', 'YA021'};
mice_interest = {'MG022', 'MG024', 'MG025', 'MG037', 'MG041', 'MG030', 'MP003', 'MG042', 'MG014', 'MG016', 'MG017', 'MG018'};
% mice_interest = {'YA021', 'MG034', 'MG035'};
% mice_interest = {'MG014', 'MG017', 'MG016', 'MG018'};

mouse_database = mouse_database(ismember(mouse_database.animal, mice_interest), :);
mouse_database = mouse_database(~isnan(mouse_database.D_prime_active), :);
mouse_database = sortrows(mouse_database, {'date', 'animal', 'D_prime_active'}, {'ascend', 'ascend', 'descend'});
[~, uniqueIdx] = unique(mouse_database(:, {'date', 'animal'}), 'rows');
mouse_database = mouse_database(uniqueIdx, :);
mouse_database.protocol = regexprep(mouse_database.protocol, '^_', '');

% batch MG014, MG017, MG016, between 06/03/2023 and 28/04/2023 these mice were re-trained and re-imaged
startDate = datetime('221230', 'InputFormat', 'yyMMdd');
endDate = datetime('230217', 'InputFormat', 'yyMMdd');
batch1 = mouse_database(mouse_database.date >= startDate & mouse_database.date <= endDate, :);
% start training of MG022, MG024, etc.
startDate = datetime('231106', 'InputFormat','yyMMdd');
batch2 = mouse_database(mouse_database.date >= startDate, :);
training = [batch1;batch2];
%%
unique_animals = unique(training.animal);
fast_learners = unique_animals;
% fast_learners = {'MG022', 'MG024', 'MG025', 'MG037', 'MG041', 'MG030', 'MG042', 'MG014', 'MG016', 'MG017', 'MG018'};
n_total = 256;        % resolution of the full colormap
n_lines = length(fast_learners);          % number of animals (lines you want to plot)
cmap_full = bone(n_total);
dark_cmap = cmap_full(round(0.25 * n_total):round(0.75 * n_total), :);

% Sample evenly from this dark portion
idx = round(linspace(1, size(dark_cmap,1), n_lines));
cmap = dark_cmap(idx, :);
% cmap = bone(length(batch_animals));     % or parula(8), turbo(8), etc.

figure; hold on;
for i = 1:length(fast_learners)
    animal = fast_learners{i};
    animal_data = training(strcmp(training.animal, animal), :);
    first_reward_tactile_idx = find(contains(animal_data.protocol, 'tactile'), 1);
    base_color = cmap(i, :) + (1 - cmap(i, :)) * 0.8;
    dark_color = cmap(i, :) + (1 - cmap(i, :)) * 0.4;
    plot(1:first_reward_tactile_idx, animal_data.correct_fraction_active(1:first_reward_tactile_idx), '-','Color', base_color,'LineWidth',3, 'DisplayName', animal);
    plot(first_reward_tactile_idx:height(animal_data), animal_data.correct_fraction_active(first_reward_tactile_idx:height(animal_data)), '-','Color', dark_color,'LineWidth',3, 'HandleVisibility', 'off');

end
pbaspect([4 1 1])

xlabel('Index');
ylabel('Value');
legend;
title('Multiple Lines with Darker Tails');
grid on;
box on;

%%
batch_animals = unique(training.animal);
aligned_data = [];

for i = 1:length(batch_animals)
    animal = batch_animals{i};
    animal_data = training(strcmp(training.animal, animal), :);
    first_reward_tactile_idx = find(contains(animal_data.protocol, 'tactile'), 1);
    if ~isempty(first_reward_tactile_idx)
        % Assign session numbers starting from the first reward_tactile session
        animal_data.Session_number = (1:height(animal_data))' - first_reward_tactile_idx;
        aligned_data = [aligned_data; animal_data];
    end
end
%%
normal_learners = {'MG022', 'MG024', 'MG025', 'MG037', 'MG041', 'MG030', 'MP003', 'MG042', 'MG014', 'MG016', 'MG017', 'MG018'};
% normal_learners = {'MG014', 'MG016', 'MG018', 'MG017'};

slow_learners= {'MG030', 'MP003', 'MG041'};
aligned_data_normal = aligned_data(ismember(aligned_data.animal, normal_learners), :);
aligned_data_slow = aligned_data(ismember(aligned_data.animal, slow_learners), :);

session_numbers_normal = unique(aligned_data_normal.Session_number);
session_numbers_slow = unique(aligned_data_slow.Session_number);

mean_performance_normal = arrayfun(@(x) mean(aligned_data_normal.correct_fraction_active(aligned_data_normal.Session_number == x)), session_numbers_normal);
mean_performance_slow = arrayfun(@(x) mean(aligned_data_slow.correct_fraction_active(aligned_data_slow.Session_number == x)), session_numbers_slow);

% custom_colormap = brewermap(length(normal_learners)+length(slow_learners), 'Spectral');



%%
full_map = brewermap(50, 'Greys');
R = full_map(:,1);
G = full_map(:,2);
B = full_map(:,3);

is_white = (R > 0.8) & (G > 0.8) & (B > 0.8);
is_black = (R < 0.2) & (G < 0.2) & (B < 0.2);

% Filter them out
trimmed_map = full_map(~(is_white | is_black), :);
n = length(unique(aligned_data_normal.animal)) + length(unique(aligned_data_slow.animal));
custom_colormap = trimmed_map(round(linspace(1, size(trimmed_map,1), n)), :);
custom_colormap = lines(n);
colormap(custom_colormap);
% Plotting
fig = figure('Name', 'Learning dynamics mice 2023-2024');
tile = tiledlayout(2,1);
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';
nexttile;
hold on;
unique_animals = unique(aligned_data_normal.animal);
for i = 1:length(unique_animals)
    animal = unique_animals{i};
    animal_data = aligned_data_normal(strcmp(aligned_data_normal.animal, animal), :);
    plot(animal_data.Session_number, animal_data.correct_fraction_active, '-','Color', [custom_colormap(i, :) 0.4],'LineWidth',4, 'DisplayName', animal);
    scatter(animal_data.Session_number, animal_data.correct_fraction_active,20, 'MarkerFaceColor', custom_colormap(i, :), 'MarkerEdgeColor', custom_colormap(i, :), 'MarkerFaceAlpha', 0.8, 'MarkerEdgeAlpha', 0.8, 'HandleVisibility','off');
end
plot(session_numbers_normal(1:end-1), mean_performance_normal(1:end-1), 'k-', 'LineWidth', 6,'HandleVisibility','off');
hx = xlabel('Training sessions', 'FontSize', 14);
hx.Position(2) = hx.Position(2) - 0.1;  % move x-label down (adjust as needed)
hx.Position(1) = 20;
hy = ylabel('Fraction correct responses', 'FontSize', 14);
hy.Position(1) = hy.Position(1) - 0.2;  
legend('Location', 'bestoutside');

xline(0, 'k-', 'LineWidth',2, 'HandleVisibility','off');
yline(0.7, 'k-', 'LineWidth', 2, 'HandleVisibility','off');
title('Regular learners', 'FontSize', 18)

nexttile
hold on
unique_animals = unique(aligned_data_slow.animal);
for i = 1:length(unique_animals)
    animal = unique_animals{i};
    animal_data = aligned_data_slow(strcmp(aligned_data_slow.animal, animal), :);
    plot(animal_data.Session_number, animal_data.correct_fraction_active, '-','Color', [custom_colormap(length(normal_learners)+i, :) 0.2],'LineWidth',4, 'DisplayName', animal);
    scatter(animal_data.Session_number, animal_data.correct_fraction_active,20, 'MarkerFaceColor', custom_colormap(i, :), 'MarkerEdgeColor', custom_colormap(i, :), 'MarkerFaceAlpha', 0.8, 'MarkerEdgeAlpha', 0.8, 'HandleVisibility','off');
end
plot(session_numbers_slow(1:end-1), mean_performance_slow(1:end-1), 'k-', 'LineWidth', 10,'HandleVisibility','off');
xlabel('Training sessions', 'FontSize', 14);
ylabel('Fraction correct responses', 'FontSize', 14);
legend('Location', 'bestoutside');
% set(hLeg, 'Box', 'off');
% set(hLeg, 'Color', [1 1 1]);
legend('Location', 'bestoutside');

xline(0, 'k-', 'LineWidth', 2,'HandleVisibility', 'off');
yline(0.7, 'k-', 'LineWidth', 2, 'HandleVisibility','off');

ylim_current = ylim;  % Get current y-axis limits
y_text = ylim_current(2) + 0.15 * range(ylim_current);  % a bit above the plot

% Add left annotation (Stage 1)
text(-max(abs(xlim)) + 20, y_text, 'Visual Rule', ...
    'HorizontalAlignment', 'center', ...
    'FontWeight', 'bold', ...
    'FontSize', 14);

% Add right annotation (Stage 2)
text(max(abs(xlim)) - 20, y_text, 'Tactile Rule', ...
    'HorizontalAlignment', 'right', ...
    'FontWeight', 'bold', ...
    'FontSize', 14);

set(gca, 'FontSize', 14, 'FontName', 'Arial', 'FontWeight', 'normal');
pbaspect([4 1 1])
% title('Slow learners', 'FontSize', 18)
%% single plot, average line for points common to all
% === Combine all learners ===
% all_learners = [normal_learners, slow_learners];
all_learners = unique(mouse_database.animal);
aligned_data_all = aligned_data(ismember(aligned_data.animal, all_learners), :);

% === Filter colormap to remove yellowish tones ===
full_map = brewermap(50, 'Set1');
R = full_map(:,1);
G = full_map(:,2);
B = full_map(:,3);
is_yellowish = (R > 0.73) & (G > 0.64);
trimmed_map = full_map(~is_yellowish, :);
n = length(all_learners);
custom_colormap = trimmed_map(round(linspace(1, size(trimmed_map,1), n)), :);

% === Align individual animals and prepare matrix ===
unique_animals = unique(aligned_data_all.animal);
num_animals = length(unique_animals);
all_x = cell(num_animals, 1);
all_y = cell(num_animals, 1);
min_rel = inf;
max_rel = -inf;

for i = 1:num_animals
    animal = unique_animals{i};
    animal_data = aligned_data_all(strcmp(aligned_data_all.animal, animal), :);
    x = animal_data.Session_number; % these are already relative to stage 2
    y = animal_data.correct_fraction_active;

    all_x{i} = x;
    all_y{i} = y;
    min_rel = min(min_rel, min(x));
    max_rel = max(max_rel, max(x));
end

% === Create shared x axis where all mice have data ===
common_x = min_rel:max_rel;
aligned_matrix = nan(num_animals, length(common_x));

for i = 1:num_animals
    [~, ia, ib] = intersect(common_x, all_x{i});
    aligned_matrix(i, ia) = all_y{i}(ib);
end

% === Compute mean only where all mice have data ===
valid_mask = all(~isnan(aligned_matrix), 1);
mean_curve = mean(aligned_matrix(:, valid_mask), 1);

% === Plotting ===
figure('Name', 'Aligned Learning Curves'); hold on;
set(gcf, 'WindowState', 'maximized');

for i = 1:num_animals
    plot(all_x{i}, all_y{i}, '-', ...
        'Color', [custom_colormap(i,:) 0.3], ...
        'LineWidth', 3, ...
        'DisplayName', unique_animals{i});
end

% Plot mean curve where all animals contributed
plot(common_x(valid_mask), mean_curve, 'k-', 'LineWidth', 4, 'HandleVisibility', 'off');
hx = xlabel('Training sessions', 'FontSize', 14);
hx.Position(2) = hx.Position(2) - 0.05;  % move x-label down (adjust as needed)
hx.Position(1) = 10;
hy = ylabel('Fraction correct responses', 'FontSize', 14);
hy.Position(1) = hy.Position(1) + 1;  



% Add reference lines
xline(0, 'k--', 'LineWidth', 2, 'HandleVisibility', 'off');
yline(0.7, 'k--', 'LineWidth', 2, 'HandleVisibility', 'off');

ylim_current = ylim;  % Get current y-axis limits
y_text = ylim_current(2) + 0.1 * range(ylim_current);  % a bit above the plot

% Add left annotation (Stage 1)
text(-max(abs(xlim)) + 20, y_text, 'Visual Rule', ...
    'HorizontalAlignment', 'center', ...
    'FontWeight', 'bold', ...
    'FontSize', 14);

% Add right annotation (Stage 2)
text(max(abs(xlim)) - 30, y_text, 'Tactile Rule', ...
    'HorizontalAlignment', 'right', ...
    'FontWeight', 'bold', ...
    'FontSize', 14);

set(gca, 'FontSize', 14, 'FontName', 'Arial', 'FontWeight', 'normal');
legend('Location', 'bestoutside');
pbaspect([4 1 1])

%%
valid_perf =  mouse_database.D_prime_active >= 1.5 & mouse_database.correct_fraction_active >= 0.7;
valid_date = mouse_database.date >= datetime('2023-01-17');
valid_rows = valid_perf & valid_date;
expert_table = mouse_database(valid_rows,:);
datestrings = datestr(expert_table.date, 'yymmdd');  
animal_ids = expert_table.animal;               
combined_ids = strcat(datestrings, "_", animal_ids);

analysis_folder = 'E:\data\analysis';

hit_visual_beginning = [];
fa_visual_beginning  = [];
hit_visual_middle = [];
fa_visual_middle  = [];
hit_visual_end = [];
fa_visual_end  = [];

hit_tactile_beginning = [];
fa_tactile_beginning  = [];
hit_tactile_middle = [];
fa_tactile_middle  = [];
hit_tactile_end = [];
fa_tactile_end  = [];
for i = 1:length(combined_ids)
    id_str = combined_ids{i};
    folder_list = dir(fullfile(analysis_folder, [id_str, '*'])); 
    folder_list = folder_list([folder_list.isdir]); 
    if ~isempty(folder_list)
        session_folder = fullfile(analysis_folder, folder_list(1).name);  % take the first match
        mat_file_path = fullfile(session_folder, 'behaviour_imaging_synched.mat');

        if exist(mat_file_path, 'file')
            disp(['Loading: ', mat_file_path]);
            data = load(mat_file_path);  
            n_licks = cellfun(@length, data.licks);
            last_ids = length(n_licks)-25;
            if sum(n_licks(last_ids:end)) <=10
                data.stimulus = data.stimulus(1:last_ids);
                data.outcome = data.outcome(1:last_ids);
                data.licks = data.licks(1:last_ids);
            end
            n = length(data.stimulus);
            n_each = floor(n / 3);
            first_idx  = 1:n_each;
            middle_idx = (n_each+1):(2*n_each);
            last_idx   = (2*n_each+1):n;
            
            first = data.outcome(first_idx);
            middle = data.outcome(middle_idx);
            last = data.outcome(last_idx);
            
            protocol_str = lower(expert_table.protocol{i});  % case-insensitive match

            if contains(protocol_str, 'tactile')
                % Tactile protocol → append to tactile-specific arrays
                hit_tactile_beginning = [hit_tactile_beginning; sum(string(first) == 'H')/(sum(string(first) == 'H') + sum(string(first) == 'M'))];
                fa_tactile_beginning  = [fa_tactile_beginning;  sum(string(first) == 'FA')/(sum(string(first) == 'FA') + sum(string(first) == 'CR'))];

                hit_tactile_middle = [hit_tactile_middle; sum(string(middle) == 'H')/(sum(string(middle) == 'H') + sum(string(middle) == 'M'))];
                fa_tactile_middle  = [fa_tactile_middle;  sum(string(middle) == 'FA')/(sum(string(middle) == 'FA') + sum(string(middle) == 'CR'))];

                hit_tactile_end = [hit_tactile_end; sum(string(last) == 'H')/(sum(string(last) == 'H') + sum(string(last) == 'M'))];
                fa_tactile_end  = [fa_tactile_end;  sum(string(last) == 'FA')/(sum(string(last) == 'FA') + sum(string(last) == 'CR'))];

            else
                % Non-tactile protocol → append to visual or generic arrays
                hit_visual_beginning = [hit_visual_beginning; sum(string(first) == 'H')/(sum(string(first) == 'H') + sum(string(first) == 'M'))];
                fa_visual_beginning  = [fa_visual_beginning;  sum(string(first) == 'FA')/(sum(string(first) == 'FA') + sum(string(first) == 'CR'))];

                hit_visual_middle = [hit_visual_middle; sum(string(middle) == 'H')/(sum(string(middle) == 'H') + sum(string(middle) == 'M'))];
                fa_visual_middle  = [fa_visual_middle;  sum(string(middle) == 'FA')/(sum(string(middle) == 'FA') + sum(string(middle) == 'CR'))];

                hit_visual_end = [hit_visual_end; sum(string(last) == 'H')/(sum(string(last) == 'H') + sum(string(last) == 'M'))];
                fa_visual_end  = [fa_visual_end;  sum(string(last) == 'FA')/(sum(string(last) == 'FA') + sum(string(last) == 'CR'))];
            end

        else
            continue;
        end
    else
        warning('No folder found for: %s', id_str);
    end
%     print('hello')

end
%%
% For visual
hit_visual = [mean(hit_visual_beginning), mean(hit_visual_middle), mean(hit_visual_end)];
fa_visual  = [mean(fa_visual_beginning),  mean(fa_visual_middle),  mean(fa_visual_end)];

% For tactile
hit_tactile = [mean(hit_tactile_beginning), mean(hit_tactile_middle), mean(hit_tactile_end)];
fa_tactile  = [mean(fa_tactile_beginning),  mean(fa_tactile_middle),  mean(fa_tactile_end)];

figure;
stages = {'Beginning', 'Middle', 'End'};

% Visual group (group 1)
bar_data_visual = [hit_visual; fa_visual]';
subplot(1,2,1)
bar(bar_data_visual, 'stacked');
title('Visual Protocol');
ylabel('Proportion');
xticklabels(stages);
ylim([0 1.4]);
legend({'Hit', 'False Alarm'}, 'Location', 'northoutside');
set(gca, 'FontSize', 12);

% Tactile group (group 2)
bar_data_tactile = [hit_tactile; fa_tactile]';
subplot(1,2,2)
bar(bar_data_tactile, 'stacked');
title('Tactile Protocol');
ylabel('Proportion');
xticklabels(stages);
legend({'Hit', 'False Alarm'}, 'Location', 'northoutside');
set(gca, 'FontSize', 12);

