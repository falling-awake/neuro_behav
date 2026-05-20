function std_data = computeMovingSTDStack(stack, window_size, varargin)
p = inputParser;
validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
addOptional(p, 'percentile', 5, validateInteger);
parse(p, varargin{:});
percentile = p.Results.percentile; % CPU usage 50-60%


% Preallocate result array
try
    result = zeros(size(stack.Data.frames),  'single');
    stack_dimensions = size(stack.Data.frames);

catch
    result = zeros(size(stack.dFF), 'single');
    stack_dimensions = size(stack.dFF);

end
fprintf('Starting to calculate sliding window std')
start_std = tic;
parfor (rr = 1:stack_dimensions(1), 20)
    fprintf('Processing pixels in row %d of %d \n', rr, stack_dimensions(1))
    try
        result(rr, :, :) = movstd(stack.Data.frames(rr, :, :), window_size, 0, 3);
    catch
        result(rr, :, :) = movstd(stack.dFF(rr, :, :), window_size, 0, 3);
    end
end
end_std = toc(start_std);
fprintf('Sliding window std computation took %f minutes \n', end_std/60);
fprintf('Getting percentile result')
start_time = tic;
std_data = prctile(result, percentile, 3);
end_time = toc(start_time);
fprintf('Percentile of std series took %f minutes \n', end_time/60);
end