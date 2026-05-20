% fig = gcf;
% axesHandles = findobj(fig, 'Type', 'axes');
for i = 1:length(axesHandles)
    cl = b(i,:);
    set(axesHandles(i), 'CLim', cl);
end
%%
current_folder = mfilename('fullpath');
if contains(current_folder,'LiveEditorEvaluationHelper')
    current_folder = matlab.desktop.editor.getActiveFilename;
end
disp(current_folder);
current_folder = fileparts(current_folder);
cd(current_folder)
disp(current_folder);
root_folder = fileparts(current_folder);
addpath(genpath(root_folder));
analysis_folder = 'E:\data\analysis';
%%
visual_sessions = {'240816_MG037__no_cam_MG', '240819_MG037__no_cam_MG', '231220_MG024_smooth_monocular__no_cam_MG' ...
    '231213_MG022_smooth_monocular__no_cam_MG', '240726_MG042__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG' ...
    '240228_MG025_rewardVisual__no_cam_MG', '240730_MG042__no_cam_MG', '240821_MP003__no_cam_MG'};
% visual_sessions = {'240816_MG037__no_cam_MG', '240819_MG037__no_cam_MG', '231220_MG024_smooth_monocular__no_cam_MG' ...
%     '231213_MG022_smooth_monocular__no_cam_MG', '240726_MG042__no_cam_MG', '231212_MG022_smooth_monocular__no_cam_MG' ...
%     '240730_MG042__no_cam_MG', '240821_MP003__no_cam_MG'};
tactile_sessions = {'231220_MG022_smooth_monocular_tactileCR__no_cam_MG', '240125_MG024_tactile__no_cam_MG' ...
    '240129_MG024_tactile__no_cam_MG', '240806_MG042_rewardTactile__no_cam_MG', '240124_MG024_tactile__no_cam_MG'};
[BW_reshaped, regress_coeff_visual] = getCoeffs(visual_sessions, analysis_folder);
[BW_reshaped_tactile, regress_coeff_tactile] = getCoeffs(tactile_sessions, analysis_folder);

%%
predictors_titles = {'Constant term', 'Licks', 'Visual', 'Visual+Tactile', 'Tactile', 'None'};
n_predictors = length(predictors_titles);
n_rows = ceil((n_predictors)/2);
fig = figure('Name', 'Regression visual');
tt = tiledlayout(n_rows, 3, 'TileSpacing', 'tight');
fig.WindowState = 'maximized';
tmp = cat(4, regress_coeff_visual{:});
validMask = all(~isnan(tmp), 4);
average_coeffs = nan(size(tmp, 1), size(tmp, 2), size(tmp, 3));
average_coeffs(validMask) = mean(tmp(validMask), 4);
% average_coeffs = mean(tmp, 4, 'omitnan');
var_coeffs = var(tmp, 0, 4);
% color_limits = [-0.25 0.25;-6 6;-1.2 1.2;-1.2 1.2;-1.2 1.2;-0.25 0.25];
for i = 1:length(predictors_titles)
    nexttile
    imagesc(squeeze(average_coeffs(i, :, :)).*outline_map);
    axis off
    colorbar;
    daspect([1 1 1])
    climits = get(gca, 'CLim');
    cl = max(abs(climits));
    set(gca, 'CLim', [-cl cl]);
%     clim(color_limits(i,:));
    title(predictors_titles{i})
end
sgtitle('Average regression coefficients across visual sessions')
colormap(brewermap(128, '-RdBu'))
%%
fig = figure('Name', 'Regression visual variance');
tt = tiledlayout(n_rows, 3, 'TileSpacing', 'tight');
fig.WindowState = 'maximized';
% color_limits = [-0.03 0.03;-8 8;-0.3 0.3;-0.3 0.3;-0.1 0.1;-0.03 0.03];
for i = 1:length(predictors_titles)
    nexttile
    imagesc(squeeze(var_coeffs(i, :, :)).*outline_map);
    axis off
    colorbar;
    daspect([1 1 1])
    climits = get(gca, 'CLim');
    cl = max(abs(climits));
    set(gca, 'CLim', [-cl cl]);
%     clim(color_limits(i,:));
    title(predictors_titles{i})
end
sgtitle('Variance across regression coefficients of visual sessions')
colormap(brewermap(128, '-RdBu'))

%%
fig = figure('Name', 'Regression Tactile');
tt = tiledlayout(n_rows, 3, 'TileSpacing', 'tight');
fig.WindowState = 'maximized';
tmp = cat(4, regress_coeff_tactile{:});
validMask = all(~isnan(tmp), 4);
average_coeffs = nan(size(tmp, 1), size(tmp, 2), size(tmp, 3));
average_coeffs(validMask) = mean(tmp(validMask), 4);
var_coeffs = var(tmp, 0, 4);
% color_limits = [-0.25 0.25;-6 6;-1.2 1.2;-1.2 1.2;-1.2 1.2;-0.25 0.25];


for i = 1:length(predictors_titles)
    nexttile
    imagesc(squeeze(average_coeffs(i, :, :)).*outline_map);
    axis off
    colorbar;
%     clim(color_limits(i,:));
    climits = get(gca, 'CLim');
    cl = max(abs(climits));
    set(gca, 'CLim', [-cl cl]);
    daspect([1 1 1])
    title(predictors_titles{i})
end
sgtitle('Average regression coefficients across tactile sessions')
colormap(brewermap(128, '-RdBu'))

fig = figure('Name', 'Regression tactile variance');
tt = tiledlayout(n_rows, 3, 'TileSpacing', 'tight');
fig.WindowState = 'maximized';
% color_limits = [-0.03 0.03;-8 8;-0.3 0.3;-0.3 0.3;-0.1 0.1;-0.03 0.03];
for i = 1:length(predictors_titles)
    nexttile
    imagesc(squeeze(var_coeffs(i, :, :)).*outline_map);
    axis off
    colorbar;
    daspect([1 1 1])
    climits = get(gca, 'CLim');
    cl = max(abs(climits));
    set(gca, 'CLim', [-cl cl]);
%     clim(color_limits(i,:));
    title(predictors_titles{i})
end
sgtitle('Variance across regression coefficients of tactile sessions')
colormap(brewermap(128, '-RdBu'))


function [BW_reshaped, regress_coeff_reshaped] = getCoeffs(visual_sessions, analysis_folder)
    BW_visual = cell(1, length(visual_sessions));
    regress_coeff_visual = cell(1, length(visual_sessions));
    for i = 1:length(visual_sessions)
        regression_path = fullfile(analysis_folder, visual_sessions{i}, 'linear_regression.mat');
        BW_visual{i} = load(regression_path, 'BW').BW;
        regress_coeff = load(regression_path, 'regression_coefficients').regression_coefficients;
        regress_coeff_visual{i} = reshape(regress_coeff, [size(regress_coeff,1), size(BW_visual{i})]);
    end
    size_visual = max(reshape(cell2mat(cellfun(@size, BW_visual, 'UniformOutput', false)), 2, [])');
    BW_reshaped = cell(1, length(visual_sessions));
    regress_coeff_reshaped = cell(1, length(visual_sessions));
    for i = 1:length(visual_sessions)
        BW = BW_visual{i};
        coeff = regress_coeff_visual{i};
        % Calculate the padding needed
        pad_size = size_visual - size(BW);
        
        % Calculate padding for each side
        pad_top = floor(pad_size(1)/2);
        pad_bottom = ceil(pad_size(1)/2);
        pad_left = floor(pad_size(2)/2);
        pad_right = ceil(pad_size(2)/2);
        
        % Pad the matrix with zeros
        BW_padded = padarray(BW, [pad_top, pad_left], 0, 'pre');
        BW_padded = padarray(BW_padded, [pad_bottom, pad_right], 0, 'post');
        BW_reshaped{i} = BW_padded;
    
        desired_size = [size(regress_coeff_visual{1},1), size_visual];
        pad_size = desired_size - size(regress_coeff_visual{i});
    
        pad_top = floor(pad_size(1)/2);
        pad_bottom = ceil(pad_size(1)/2);
        
        pad_left = floor(pad_size(2)/2);
        pad_right = ceil(pad_size(2)/2);
        
        pad_front = floor(pad_size(3)/2);
        pad_back = ceil(pad_size(3)/2);
        
        % Pad the matrix with zeros
        coeff_padded = padarray(regress_coeff_visual{i}, [pad_top, pad_left, pad_front], 0, 'pre');
        coeff_padded = padarray(coeff_padded, [pad_bottom, pad_right, pad_back], 0, 'post');
        regress_coeff_reshaped{i} = coeff_padded;
    end
    
    for i = 1:length(visual_sessions)
        a = BW_reshaped{i};
        a = double(a);
        a(a==0) = nan;
        b = regress_coeff_reshaped{i};
        b = reshape(b, 6, []);
        a1 = reshape(a, 1, []);
        c = b.*a1;
        c = reshape(c, [6 size(a)]);
        regress_coeff_reshaped{i} = c;
    end
end