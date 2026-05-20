function matrix = paddmatrix(map, height, width)
    % pad matrix with zeros untill desired end size height x width
    [rows, columns] = size(map);
    rowsPre = floor((height - rows)/2); % from here on padding with zero to center the brain on the image
    collsPre = floor((width - columns)/2);
    map = padarray(map, [rowsPre, collsPre], 0, 'both');
    map(height, width) = 0;
    matrix = map;
end
