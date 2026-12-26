clc;close all;clear;

% 1
[selectedFile,selectedPath]=uigetfile({'*.jpg;*.bmp;*.png;*.tif'},'Choose an image');
imagePath=[selectedPath,selectedFile];

% 2
plateImage=imread(imagePath);
figure;
subplot(2,3,1);
imshow(plateImage);
plateImage=imresize(plateImage,[300 500]);
subplot(2,3,2);
imshow(plateImage);

% 3
plateImage=mygrayfun(plateImage);
subplot(2,3,3);
imshow(plateImage);

% 4
binaryThreshold=90;
plateImage=~mybinaryfun(plateImage,binaryThreshold);
subplot(2,3,4);
imshow(plateImage);

% 5
plateImage=myremoveobject(plateImage,300);
subplot(2,3,5);
imshow(plateImage);

% 6
[labelMatrix,segmentTotal]=mysegmentation(plateImage);

% 7
trainingData=load('TRAININGSET');
templateStack=double(cat(3,trainingData.TRAIN{1,:}));
templateCentered=templateStack-mean(mean(templateStack,1),2);
templateNorm=sqrt(sum(sum(templateCentered.^2,1),2));
figure
plateText=[];
spareList=[];
for segIdx=1:segmentTotal
   [rowIdx,colIdx]=find(labelMatrix==segIdx);
   segmentImage=plateImage(min(rowIdx):max(rowIdx),min(colIdx):max(colIdx));
   imshow(segmentImage)
   segmentImage=imresize(segmentImage,[42,24]);
   imshow(segmentImage)
   pause(0.2)
   segmentCentered=double(segmentImage)-mean(double(segmentImage(:)));
   matchScores=reshape(sum(sum(templateCentered.*segmentCentered,1),2)./(templateNorm*sqrt(sum(segmentCentered(:).^2))),1,[]);
   [bestScore,bestIdx]=max(matchScores);
    if bestScore>.45
       matchedChar=cell2mat(trainingData.TRAIN(2,bestIdx));       
       plateText=[plateText matchedChar];
    end
end

% 8
outputFileId = fopen('number_Plate.txt', 'wt');
fprintf(outputFileId,'%s\n',plateText);
fclose(outputFileId);
winopen('number_Plate.txt')
