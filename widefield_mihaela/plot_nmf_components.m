folder_name = 'E:\data\analysis\231211_MG022_smooth_monocular__no_cam_MG';
cd(folder_name)
nmf_components = load('NNMF_components.mat');
W = nmf_components.W;
H = nmf_components.H;
masks = load('masks.mat');
BW = masks.BW;
%%
atlas = load('registered_map_bothHS.mat');
registered = atlas.registered;
region_acronyms = atlas.region_acronyms;
outline = registered;
outline(find(registered)) = 1;
outline_map = round(diff(registered),1);
outline_map2 = outline_map;
inds = find(outline_map);
inds_zero = find(outline_map == 0);
outline_map2(inds) = 0;
outline_map2(inds_zero) = 1;
outline_map2(end+1,:) = 1;
outline_map = outline_map2;
clear inds inds_zero outline_map2
%% brain outline, outline map, crop registered and outline map
opts = load(fullfile('behaviour_imaging_synched.mat'));
opts.N_TRIALS = length(opts.stimulus);
opts.trials = cell(1, opts.N_TRIALS);
opts.imgSize = [512,512];
opts = getPreStim(opts);
opts = getStimDuration(opts);
try
    opts = getActiveTrials(opts, 20); % window_size = 20
catch
    opts.activeTrials = ones(1, opts.N_TRIALS);
end
try
    opts.fps = double(opts.fps);
catch 
    opts.fps = double(25);
end
opts.stimStartFrame = round(opts.preStim*opts.fps);
%%
rectout = cropByBrainMask(outline);
outline_map_cropped = imcrop(outline_map, rectout);
outline_cropped = imcrop(outline, rectout);
shapes = size(outline_map_cropped);
n_components = size(W,2);
Wc=reshape(W,shapes(1),shapes(2),n_components);
%%
fig = figure('Name', 'NMF Components top 20');
tile = tiledlayout('flow');
tile.Padding = "compact";
tile.TileSpacing = "tight";
fig.WindowState = 'maximized';
n_components = nnmf_components.n_components;
for cc = 1:n_components
    nexttile
%     h = imagesc(img_data.*outline_map_cropped'.*outline_cropped');
    img_data = rot90(squeeze(Wc(:,:,cc)), -1);

    h = imagesc(img_data);
    set(h, 'AlphaData', ~isnan(img_data));
    colormap(brewermap(128, '*Spectral'))
    daspect([1, 1, 1]);
    colorbar
    xticks([])
    yticks([])
    title(sprintf('C:%d', cc))
end
tmp = split(folder_name, '\');
session_name = tmp{end};
sgtitle(sprintf('%s - NNMF: %d components', session_name, n_components), 'interpreter', 'none')
% savefig('nmf_components.fig');
% saveas(gcf, 'nmf_components.png');