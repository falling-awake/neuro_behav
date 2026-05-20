function stack = zscoreStack(stack, mean_data, std_data, varargin)
    p = inputParser;
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 500, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; % CPU usage 50-60%
    try
        for startIdx = 1:chunkSize:length(stack.Data.frames)
            endIdx = min(startIdx + chunkSize - 1, size(stack.Data.frames, 3));
            stack.Data.frames(:, :, startIdx:endIdx) = bsxfun(@minus, stack.Data.frames(:, :, startIdx:endIdx), mean_data);
            stack.Data.frames(:, :, startIdx:endIdx) = bsxfun(@rdivide, stack.Data.frames(:, :, startIdx:endIdx), std_data);
        end
    catch
        for startIdx = 1:chunkSize:size(stack.dFF, 3)
            endIdx = min(startIdx + chunkSize - 1, size(stack.dFF, 3));
            stack.dFF(:, :, startIdx:endIdx) = bsxfun(@minus, stack.dFF(:, :, startIdx:endIdx), mean_data);
            stack.dFF(:, :, startIdx:endIdx) = bsxfun(@rdivide, stack.dFF(:, :, startIdx:endIdx), std_data);
        end
    end
end