function ICrecognition(IC_Image, PCB_Image)

    icGray = mygrayfun(imread(IC_Image));
    pcbGray = mygrayfun(imread(PCB_Image));

    figure; 
    imshow(pcbGray);
    hold on;

    rotatedTemplates = {icGray, rot90(icGray,2)};

    for rotIdx = 1:2
        currentTemplate = rotatedTemplates{rotIdx};
        correlationMap = normxcorr2(currentTemplate, pcbGray);
        [peakRows, peakCols] = find(correlationMap > 0.5);
        [templateHeight,templateWidth] = size(currentTemplate);
        matchCount = numel(peakRows);
        matchBoxes = [peakCols-templateWidth+1, peakRows-templateHeight+1, ...
            repmat(templateWidth,matchCount,1), repmat(templateHeight,matchCount,1)];
        for boxIdx = 1:matchCount
            rectangle('Position', matchBoxes(boxIdx,:), 'EdgeColor', 'b');
        end
    end
    hold off;
end
