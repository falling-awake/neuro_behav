function [mean_image, std_image] = getMeanSTDStack(stack, varargin)
    p = inputParser;
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 500, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; % CPU usage 50-60%
    try
        stack_dimensions = size(stack.Data.frames);
        mean_image = squeeze(mean(stack.Data.frames, 3, 'omitnan'));
    catch
        stack_dimensions = size(stack.dFF);
        mean_image = squeeze(mean(stack.dFF, 3, 'omitnan'));
    end
    mean_image2 = reshape(mean_image, [stack_dimensions(1), stack_dimensions(2), 1]);
    varSum = zeros(stack_dimensions(1), stack_dimensions(2), 'single');
    for startIdx = 1:chunkSize:stack_dimensions(3)
        endIdx = min(startIdx + chunkSize - 1, stack_dimensions(3));
        try
            chunk = stack.dFF(:, :, startIdx:endIdx);
        catch
            chunk = stack.Data.frames(:, :, startIdx:endIdx);
        end
        % Accumulate the sum of squared differences from the mean
        varSum = varSum + sum((chunk - mean_image2).^2, 3);
    end
    std_image = squeeze(sqrt(varSum/(stack_dimensions(3) - 1)));
%     std_image = squeeze(std(session_cropped));
end