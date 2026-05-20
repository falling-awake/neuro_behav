function stack = applydFFStack(stack, f_zero, varargin)
    p = inputParser;
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 500, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; % CPU usage 50-60%
    for startIdx = 1:chunkSize:size(stack.Data.frames, 3)
        endIdx = min(startIdx + chunkSize - 1, size(stack.Data.frames, 3));
        chunk = stack.Data.frames(:, :, startIdx:endIdx);
        interim = bsxfun(@minus, chunk, f_zero); % subtract
        interim = bsxfun(@rdivide, interim, f_zero); % divide
        stack.Data.frames(:, :, startIdx:endIdx) = interim;
    end
end