%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% This script produces a matrix image of the dorsal cortex match to
% recording resolution. The script is based on json file with cortical
% region boarders coordinates saved from Juao's python gui. Allen Atlas of
% adult mouse, 2017, voxel resolution = 10 micron.
% Implemented: rig2 - Virginie recordings (501x502) and widefield rig (2x
% objective).
% To produce new atlas matched to another recording resolution, you need to
% introduce your rig (line 18) and specify your image resolution (micron
% per pixel, line 27 onward). For new recordings, put a break point at line
% 63 to continue manually with cropping/padding. 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%
current_folder = fullfile(pwd);
root_folder = fileparts(current_folder); 
addpath(genpath(root_folder))
fname_atlas = fullfile(root_folder, 'utils', 'dorsal_cortex_ccf_labels.json');
RIG = 'widefield_2x'; % options: rig2 (502 x 501), widefield_2x, widefield_4x
ccf_regions = readJson(fname_atlas);
figure('Name', 'Atlas from json')
colors = parula(length(ccf_regions));
LEFT_HS = true;
if strcmp(RIG, 'widefield_2x')
    resolution = ceil(15000/512); % 15mm per height/width at widefield rig
elseif strcmp(RIG, 'widefield_4x')
    resolution = ceil(8000/512); % 8mm per height/.width at widefield rig 4x objective
elseif strcmp(RIG, 'rig2')
    resolution = ceil(7000/501); % 7mm per height/width on rig 2
end
for i = 1:length(ccf_regions)
    x = ccf_regions(i).left_x;
    y = ccf_regions(i).right_y;
    fill(x,y, colors(i,:));
    hold on
    xr = ccf_regions(i).right_x;
    yr = ccf_regions(i).right_y;
    fill(xr,yr, colors(i,:));
    hold on
end
set(gca, 'YDir', 'reverse');
daspect([1 1 1]);
xlim = get(gca, 'XLim');
ylim = get(gca, 'YLim');
set(gca, 'Visible', 'off')
%%
% resmatch starts here
[X,Y] = meshgrid(xlim(1):0.005:xlim(2), ylim(1):0.005:ylim(2));
maskall = zeros(length(X), length(Y));
for i = 1:length(ccf_regions)
    x = ccf_regions(i).left_x;
    y = ccf_regions(i).right_y;
    [in,on] = inpolygon(X,Y,x,y);
    maskall(in) = i;
    maskall(on) = i;
    xr = ccf_regions(i).right_x;
    yr = ccf_regions(i).right_y;
    [in,on] = inpolygon(X,Y,xr,yr);
    maskall(in) = i+length(ccf_regions);
    maskall(on) = i+length(ccf_regions);
end
maskall = imresize(maskall, 5/resolution);
%%
if strcmp(RIG, 'widefield_2x')
    maskall = paddmatrix(maskall, 512, 512);
    if LEFT_HS
        maskall(:, 256:end) = 0;
    end
elseif strcmp(RIG, 'widefield_4x')
    maskall = maskall(186:186+511, 30:30+511);
    % maskall = round(maskall,4); % experimental
elseif strcmp(RIG, 'rig2')
    maskall = maskall(51:788,56:806);
    maskall = maskall(end-500:end,1:502);
end
region_acronyms = arrayfun(@(x) ccf_regions(x).acronym, 1 : length(ccf_regions), 'UniformOutput', false);
regions_acronymsRH = cellfun(@(x) append(x, '_RH'), region_acronyms, 'UniformOutput', false);
region_acronyms = [region_acronyms regions_acronymsRH];
% maskall = rot90(maskall); % for widefield recordings
figure('Name', 'Atlas reconstructed and resolution matched')
imagesc(maskall)
daspect([1 1 1])
save(fullfile(root_folder, 'utils', 'dorsal_cortex_wfield_2x_resmatch.mat'), 'maskall', 'region_acronyms', 'resolution');