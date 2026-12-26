clear;
close all;
clc;

[selectedFile,selectedPath]=uigetfile({'*.jpg;*.bmp;*.png;*.tif'},'Choose an image');
imagePath=[selectedPath,selectedFile];

scriptFolder=fileparts(mfilename('fullpath'));
blueTemplate=imread(fullfile(scriptFolder,'blue_template.png'));

carImage=imread(imagePath);
figure;
subplot(2,3,1);
imshow(carImage);
carImage=imresize(carImage,[NaN,800]);
subplot(2,3,2);
imshow(carImage);

redCorr = normxcorr2(blueTemplate(:,:,1), carImage(:,:,1));
greenCorr = normxcorr2(blueTemplate(:,:,2), carImage(:,:,2));
blueCorr = normxcorr2(blueTemplate(:,:,3), carImage(:,:,3));

meanCorr = (redCorr + greenCorr + blueCorr) / 3;
subplot(2,3,3);
imshow(meanCorr,[])
title('Correlation');

[peakValue, peakIndex] = max(meanCorr(:));
[peakRow, peakCol] = ind2sub(size(meanCorr), peakIndex);

templateRecX = peakCol-size(blueTemplate,2);
templateRecY = peakRow-size(blueTemplate,1);
templateRecW = size(blueTemplate,2);
templateRecH = size(blueTemplate,1);
imshow(carImage);
rectangle('Position', [templateRecX, templateRecY, ...
    templateRecW, templateRecH], 'EdgeColor', 'r');
title('Detected Template');

cropX=templateRecX-10;
cropY=templateRecY-12;
plateCrop=imcrop(carImage,[cropX,cropY,350,100]);
subplot(2,3,4)
imshow(plateCrop);

plateImage=rgb2gray(plateCrop);
subplot(2,3,3);
imshow(plateImage);

plateImage=~imbinarize(plateImage);
subplot(2,3,4);
imshow(plateImage);

plateImage=bwareaopen(plateImage,250);
subplot(2,3,5);
imshow(plateImage);

figure
imshow(plateImage)
[labelMatrix,segmentTotal]=bwlabel(plateImage);
boxProps=regionprops(labelMatrix,'BoundingBox');
hold on
for segIdx=1:segmentTotal
    rectangle('Position',boxProps(segIdx).BoundingBox,'EdgeColor','g','LineWidth',2)
end
hold off

trainingData=load('TRAININGSET2');
templateStack=double(cat(3,trainingData.TRAIN2{1,:}));
templateCentered=templateStack-mean(mean(templateStack,1),2);
templateNorm=sqrt(sum(sum(templateCentered.^2,1),2));
figure
plateText=[];
spareList=[];
for segIdx=1:segmentTotal
    [rowIdx,colIdx]=find(labelMatrix==segIdx);
    segmentImage=plateImage(min(rowIdx):max(rowIdx),min(colIdx):max(colIdx));
    imshow(segmentImage)
    segmentImage=imresize(segmentImage,[100,80]);
    imshow(segmentImage)
    pause(0.2)

    segmentCentered=double(segmentImage)-mean(double(segmentImage(:)));
    matchScores=reshape(sum(sum(templateCentered.*segmentCentered,1),2)./(templateNorm*sqrt(sum(segmentCentered(:).^2))),1,[]);

    [bestScore,bestIdx]=max(matchScores);
     if bestScore>.45
        matchedChar=cell2mat(trainingData.TRAIN2(2,bestIdx));       
        plateText=[plateText matchedChar];
     end
end

outputFileId = fopen('number_Plate.txt', 'wt');
fprintf(outputFileId,'%s\n',plateText);
fclose(outputFileId);
winopen('number_Plate.txt')
