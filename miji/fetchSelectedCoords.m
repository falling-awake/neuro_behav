function [selectionResults, axisIndices] = fetchSelectedCoords(MIJ, IJ, stackName, options)

arguments
    MIJ
    IJ
    stackName
    options.threeD logical = 1
end

axisIndices = nan(1,3);
IJ.runMacro(['selectWindow("' stackName '");']);
MIJ.run('Clear Results');
% Get points coordinates
IJ.runMacro('Measure');
selectionResults = MIJ.getResultsTable;
col = MIJ.getListColumns;cl = cell(col);
axisIndices(1) = find(strcmp(cl, 'X'));
axisIndices(2) = find(strcmp(cl, 'Y'));
if options.threeD
    axisIndices(3) = find(strcmp(cl, 'Slice'));
else 
    axisIndices(3) = [];
end
MIJ.run("Select None");
MIJ.run('Clear Results');
IJ.selectWindow("Results"); IJ.run("Close");

end