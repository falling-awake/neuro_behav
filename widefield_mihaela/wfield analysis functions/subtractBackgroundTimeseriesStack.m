function stack = subtractBackgroundTimeseriesStack(stack, background_signal, varargin)
    p = inputParser;
    if size(stack.Data.frames, 3) ~= length(background_signal)
        error('Data and background time series are not of the same length')
    end
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 500, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; % CPU usage 50-60%
    for startIdx = 1:chunkSize:length(background_signal)
        endIdx = min(startIdx + chunkSize - 1, length(background_signal));
        stack.Data.frames(:, :, startIdx:endIdx) = bsxfun(@minus, stack.Data.frames(:, :, startIdx:endIdx), permute(background_signal(startIdx:endIdx), [3, 1, 2]));
    end
end