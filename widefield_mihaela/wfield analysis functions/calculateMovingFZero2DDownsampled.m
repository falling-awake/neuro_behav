function stack = calculateMovingFZero2DDownsampled(stack, varargin)
 p = inputParser;
 validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
 addOptional(p, 'chunkSize', 500, validateInteger);
 addOptional(p, 'downsample_factor', 10, validateInteger);
 addOptional(p, 'window_size', 1500, validateInteger); % window size for movquant in sampling points in time domain
 addOptional(p, 'chunkSizeRows', 24, validateInteger); % chunks of rows to be processed at once. To compute chunk size in Gb: (chunkSizeRows*stack dim(2)* stack dim(3)*4 (for single))/1e9
 parse(p, varargin{:});
 chunkSize = p.Results.chunkSize; % CPU usage 50-60%
 window_size = p.Results.window_size;
 downsample_factor = p.Results.downsample_factor;
 chunkSizeRows = p.Results.chunkSizeRows; % 15 Gb worst case scenario (uncropped data 512 by 512 sampled at 50 Hz (300000 time points))

disp('Creating matrix for F0 values')
% f_zero = nan([size(stack.Data.frames,1), length(1:downsample_factor:size(stack.Data.frames,2))], 'single');
f_zero_size = [size(stack.Data.frames,1), length(1:downsample_factor:size(stack.Data.frames,2))];

tic;
fprintf('Running moving percentile to calculate F0... \n')
num_chunks = ceil(f_zero_size(1)/chunkSize);
num_pixels = f_zero_size(1);

f_zero_cell = cell(num_chunks, 1);
parfor chunk_idx = 1:num_chunks
    fprintf('Processing pixels chunk %d of %d \n', chunk_idx, num_chunks)
    start_idx = (chunk_idx - 1) * chunkSize + 1;
    end_idx = min(chunk_idx * chunkSize, num_pixels);
    data_slice = stack.Data.frames(start_idx:end_idx, 1:downsample_factor:end);
    chunk_result = movquant(data_slice, 0.07, window_size, 2, 'omitnan', 'truncate');
    
    % Store the result in the temporary cell array
    f_zero_cell{chunk_idx} = chunk_result;
end
T = toc;
fprintf('F0 calculation took %.2f minutes. \n', T/60)

fprintf('Calculating dF/F... \n')
tic
f_zero = cell2mat(f_zero_cell);
% f_zero_upsampled = imresize3(f_zero, [size(stack.Data.frames, 1), size(stack.Data.frames, 2), size(stack.Data.frames, 3)], 'linear');
f_zero = repelem(f_zero, 1, downsample_factor);

for startIdx = 1:chunkSize:size(stack.Data.frames, 2)
    endIdx = min(startIdx + chunkSize - 1, size(stack.Data.frames, 2));
    chunk = stack.Data.frames(:, startIdx:endIdx);
    f_zero_chunk = f_zero(:, startIdx:endIdx);
    stack.Data.frames(:, startIdx:endIdx) = (chunk - f_zero_chunk)./f_zero_chunk; % F-F0 / F0
end
T = toc;
fprintf('dF/F calculation took %.2f minutes. \n', T/60)

end