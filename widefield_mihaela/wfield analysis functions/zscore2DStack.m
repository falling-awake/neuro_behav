function stack = zscore2DStack(stack, mean_data, std_data, varargin)
    p = inputParser;
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 1000, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; % CPU usage 50-60%
    try
        for startIdx = 1:chunkSize:size(stack.Data.frames, 2)
            endIdx = min(startIdx + chunkSize - 1, size(stack.Data.frames, 2));
            stack.Data.frames(:, startIdx:endIdx) = stack.Data.frames(:,startIdx:endIdx) - mean_data;
            stack.Data.frames(:, startIdx:endIdx) = stack.Data.frames(:,startIdx:endIdx)./std_data;
        end
    catch
        for startIdx = 1:chunkSize:size(stack.dFF, 2)
            endIdx = min(startIdx + chunkSize - 1, size(stack.dFF, 2));
            stack.dFF(:, startIdx:endIdx) = stack.dFF(:,startIdx:endIdx) - mean_data;
            stack.dFF(:, startIdx:endIdx) = stack.dFF(:,startIdx:endIdx)./std_data;
        end
    end
end