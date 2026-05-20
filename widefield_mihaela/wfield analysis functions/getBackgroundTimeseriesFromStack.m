function background_signal = getBackgroundTimeseriesFromStack(stack_background, varargin)
    p = inputParser;
    background_signal = zeros(1, size(stack_background.Data.frames, 3));
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 500, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; 
    for startIdx = 1:chunkSize:length(background_signal)
        endIdx = min(startIdx + chunkSize - 1, length(background_signal));
        chunk = stack_background.Data.frames(:, :, startIdx:endIdx);
        percentile = squeeze(prctile(chunk, 0.5, [1 2]));
%         min_data = squeeze(min(chunk, [], [1,2]));
        background_signal(startIdx:endIdx) = percentile;
    end
end