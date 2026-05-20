videoFile = 'E:\data\facecam\231221_MG022_smooth_monocular_tactileCR__no_cam_MG\2023-12-21_09-50-51.mp4';
v = VideoReader(videoFile);
numFrames = floor(v.Duration * v.FrameRate);
frames = cell(1, numFrames);
for i = 1:numFrames
    frames{i} = readFrame(v);
end
%%
frameSize = v.Height * v.Width;
videoMatrix = zeros(frameSize, v.NumFrames, 'double');

for i = 1:v.NumFrames
    frame = rgb2gray(readFrame(v));
    videoMatrix(:, i) = frame(:);
end
%%
videoMatrixMean = mean(videoMatrix, 2);
videoMatrixNorm = videoMatrix - videoMatrixMean;
% Apply PCA
[coeff, score, ~, ~, explained] = pca(videoMatrixNorm');

% Optionally, inspect the explained variance to decide how many components to keep
cumulativeExplained = cumsum(explained);

figure('Name', 'PCA on vide0')
plot(cumulativeExplained);
xlabel('Number of Components');
ylabel('Cumulative Explained Variance');
%%
normCell = cell(1, v.NumFrames);
for i = 1:numFrames
    normCell{i} = reshape(videoMatrixNorm(:, i), [v.Height, v.Width]);
end
%% Create a figure for displaying the image and slider
fig = figure('Name', 'Frame Viewer', 'NumberTitle', 'off');
ax = axes(fig);
frameImage = imagesc(ax, normCell{1});
colormap gray

axis off; % Hide axis for better visualization

% Create a slider for frame selection
slider = uicontrol('Parent', fig, 'Style', 'slider', 'Position', [150, 5, 300, 20], ...
    'value', 1, 'min', 1, 'max', v.NumFrames, 'SliderStep', [1/(v.NumFrames-1) , 10/(v.NumFrames-1)]);

% Add a listener to the slider for continuous update
addlistener(slider, 'ContinuousValueChange', @(src, event) updateFrame(src, frameImage, normCell));

% Function to update the frame based on the slider position
function updateFrame(slider, imageHandle, frames)
    % Round slider value since frame index has to be an integer
    frameIndex = round(slider.Value);
    % Update the image data
    imageHandle.CData = frames{frameIndex};
end