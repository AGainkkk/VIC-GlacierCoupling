function copy_patern_files(srcFolder, dstFolder, patern)
%COPY_PATERN_FILES Copy matching files while preserving subdirectories.
%   The public function name and PATERN argument retain their historical
%   spelling for compatibility with existing callers.

    % Include matching files in all source subdirectories.
    matFiles = dir(fullfile(srcFolder, '**', patern));

    for k = 1:length(matFiles)
        srcFilePath = fullfile(matFiles(k).folder, matFiles(k).name);

        % Remove the source prefix to obtain the relative subdirectory.
        relativePath = strrep(matFiles(k).folder, srcFolder, '');
        dstSubFolder = fullfile(dstFolder, relativePath);

        if ~exist(dstSubFolder, 'dir')
            mkdir(dstSubFolder);
        end

        dstFilePath = fullfile(dstSubFolder, matFiles(k).name);
        copyfile(srcFilePath, dstFilePath);
    end
end
