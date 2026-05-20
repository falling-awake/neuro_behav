function output = readJson(filename)
% Just reads a json file.
% filename: full path to json file of interest
    fid = fopen(filename);
    raw = fread(fid, inf);
    str = char(raw');
    fclose(fid);
    output = jsondecode(str);
end