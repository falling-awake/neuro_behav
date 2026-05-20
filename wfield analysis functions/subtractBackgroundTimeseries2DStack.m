function stack = subtractBackgroundTimeseries2DStack(stack, background_signal, varargin)
    p = inputParser;
    if size(stack.Data.frames, 2) ~= length(background_signal)
        error('Data and background time series are not of the same length')
    end
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 500, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; % CPU usage 50-60%
    stack.Data.frames = bsxfun(@minus, stack.Data.frames, background_signal);
end