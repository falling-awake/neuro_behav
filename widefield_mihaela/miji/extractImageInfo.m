function infoPath = extractImageInfo(MIJ, IJ, windowName, originalPath)

IJ.runMacro(['selectWindow("' windowName '");']);
MIJ.run("Show Info...");
[origDir, Fname, ~] = fileparts(originalPath);
infoPath = fullfile(origDir, sprintf('%s_fileInfo.txt', Fname));
MIJ.run("Text...", sprintf("save=[%s]", infoPath));
IJ.run("Close");
end