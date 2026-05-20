function stack = calculateMovingFZero(stack, varargin)
 p = inputParser;
 validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
 addOptional(p, 'chunkSize', 500, validateInteger);
 addOptional(p, 'window_size', 1500, validateInteger); % window size for movquant in sampling points in time domain
 addOptional(p, 'chunkSizeRows', 24, validateInteger); % chunks of rows to be processed at once. To compute chunk size in Gb: (chunkSizeRows*stack dim(2)* stack dim(3)*4 (for single))/1e9
 parse(p, varargin{:});
 chunkSize = p.Results.chunkSize; % CPU usage 50-60%
 window_size = p.Results.window_size;
 chunkSizeRows = p.Results.chunkSizeRows; % 15 Gb worst case scenario (uncropped data 512 by 512 sampled at 50 Hz (300000 time points))

disp('Creating matrix for F0 values')
f_zero = nan(size(stack.Data.frames), 'single');
f_zero_size = size(stack.Data.frames);
% stack_dimensions = size(stack.Data.frames);
% for rr = 1:chunkSizeRows:stack_dimensions(1)
%     rr_end = min(rr + chunkSizeRows - 1, stack_dimensions(1));
%     start_chunk_time = tic;
%     fprintf('Calculating moving quantile for row %d to row %d in %d \n', rr, rr_end, stack_dimensions(1))
%     f_zero_chunk = movquant(stack.Data.frames(rr:rr_end,:, :), 0.07, window_size, 3, 'omitnan', 'truncate');
%     end_time_chunk = toc(start_chunk_time);
%     fprintf('Calculating moving quantile for row %d to row %d took %.2f \n', rr, end_time_chunk/60)
%     fprintf('Calculating dFF for row %d \n', rr)
%     dFF_time = tic;
%     for startIdx = 1:chunkSize:stack_dimensions(3)
%         endIdx = min(startIdx + chunkSize - 1, stack_dimensions(3));
%         chunk = stack.Data.frames(rr:rr_end, :, startIdx:endIdx);
%         stack.Data.frames(rr:rr_end, :, startIdx:endIdx) = (chunk - f_zero_chunk)./f_zero_chunk; % F-F0 / F0
%     end
%     end_dFF_time = toc(dFF_time);
%     fprintf('Calculating dFF for row %d to row %d took %.2f minutes \n', rr, rr_end, end_dFF_time/60)
% end

% for startIdx = 1:chunkSize:size(stack.Data.frames, 3)
%     start_chunk_time = tic;
%     fprintf('Calculating moving quantile for chunk in time \n')
%     endIdx = min(startIdx + chunkSize - 1, size(stack.Data.frames, 3));
%     chunk = stack.Data.frames(:, :, startIdx:endIdx);
%     f_zero_chunk = movquant(stack.Data.frames(:,:, startIdx:endIdx), 0.07, window_size, 3, 'omitnan', 'truncate');
%     end_time_chunk = toc(start_chunk_time);
%     fprintf('Calculating moving qunatile for chunk took %.2f minutes. \n', end_time_chunk/60)
% %     f_zero_chunk = f_zero(:, :, startIdx:endIdx);
%     tic;
%     stack.Data.frames(:, :, startIdx:endIdx) = (chunk - f_zero_chunk)./f_zero_chunk; % F-F0 / F0
%     T = toc;
%     fprintf('Calculating dFF for chunk took %.2f minutes. \n', T/60);
% end

tic;
fprintf('Running moving percentile to calculate F0... \n')
parfor (rr = 1:f_zero_size(1), 24)
    fprintf('Processing pixels in row %d of %d \n', rr, f_zero_size(1))
%     for cc = 1:1:size(stack.Data.frames, 2)
        f_zero(rr,:,:) = movquant(stack.Data.frames(rr,:,:), 0.07, window_size, 3, 'omitnan', 'truncate');
%     end
end
T = toc;
fprintf('F0 calculation took %.2f minutes. \n', T/60)

fprintf('Calculating dF/F... \n')
tic
for startIdx = 1:chunkSize:size(stack.Data.frames, 3)
    endIdx = min(startIdx + chunkSize - 1, size(stack.Data.frames, 3));
    chunk = stack.Data.frames(:, :, startIdx:endIdx);
    f_zero_chunk = f_zero(:, :, startIdx:endIdx);
    stack.Data.frames(:, :, startIdx:endIdx) = (chunk - f_zero_chunk)./f_zero_chunk; % F-F0 / F0
end
T = toc;
fprintf('dF/F calculation took %.2f minutes. \n', T/60)

%% Alternative method that may have a lighter continuous use of space. 

% Doesn't want to run because of parfor restrictions - maybe no better

% stack_size = size(stack.Data.frames);
% fprintf('Running moving percentile for F0 and calculating dF/F... \n')
% for rr = 1:stack_size(1)
%     fprintf('Processing pixels in row %d of %d \n', rr, size(f_zero, 1))
%     parfor cc = 1:stack_size(2)
%         f_zero_pixel = movquant(stack.Data.frames(rr,cc,:), 0.07, 1500, 3, 'omitnan', 'truncate');
%         stack.Data.frames(rr,cc,:) = (stack.Data.frames(rr,cc,:) - f_zero_pixel ) ./ f_zero_pixel;
%     end
% end
% toc

end