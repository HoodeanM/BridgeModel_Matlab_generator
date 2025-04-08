% #Hoodean Malekzadeh
% This code Provides step by Step guide to create bridges in OpenSees
%% input
clc; clear all;
modelFolder = 'name of the folder';

%% calculate some parameters
inputDir = sprintf('../%s/%s', modelFolder, 'inputs');
run (inputDir);

LExit = (WBay-(nColumn-1)*LColSpace)/2.0;
nGridBayX = (nColumn-1)*nMiddleGridX + nColumn + 2;
zDeck = DzFoot/2 + HCol + HDeck/2/2;
LSegmY = LColSpace/(nMiddleGridX+1);

modelFileName = sprintf('../%s/%s', modelFolder, 'model.tcl');
fileId = fopen(modelFileName, 'w');

iTop = nSegmCol + 14; % an index for tags of all nodes on deck elevation
iAbut = iTop+1;
iGround = iAbut+1;

%% length of bridge
LBridge = 0.;
for i = 1:size(LBay,2)
    LBridge = LBridge + LBay(i);
end

%% generate deck and abutment nodes

fprintf(fileId, 'model BasicBuilder -ndm 3\n');
fprintf(fileId, '\n###################\n# Deck and abutment nodes \n###################\n\n');

rigidMatTag = 100;
fprintf(fileId, 'uniaxialMaterial Elastic %d %f\n', rigidMatTag, Ec*amplifyMat);

deckNodeList = zeros(1,nGridBayX);
abutNodeList = zeros(1,nGridBayX);
iNumDeck = 1;
iNumAbut = 1;
for iBay = 0:nBay
    
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
    if (iBay == 0)
        bayDistance = 0;
    else
        bayDistance = bayDistance + LBay(iBay);
    end
    
    if iBay < nBay
        LSegmX = LBay(iBay+1)/(nGridSpanY+1.);
    end
    
    for i = 1:nGridBayX
        fprintf(fileId, '\n# i = %d\n', i);
        
        if i == 1
            y = -WBay/2;
        elseif i== nGridBayX
            y = WBay/2;
        else
            y = (-WBay/2 + LExit) + (i-2)*LSegmY;
        end
        
        
        % abutment nodes, ground side
        if iBay == 0
            x = 0.;
        elseif iBay == nBay
            x = LBridge;
        end
        
        % abutment nodes
        if (iBay == 0 || iBay == nBay) && i~=1 && i~=nGridBayX
            j=0;
            % ground side
            nodeTag = sprintf('%d', iGround,iBay,i,j);
            fprintf(fileId,'node %s %f %f %f\n', nodeTag, x, y, zDeck);
            % abutment side
            nodeTag = sprintf('%d', iAbut,iBay,i,j);
            fprintf(fileId,'node %s %f %f %f\n', nodeTag, x, y, zDeck);
            abutNodeList(1,iNumAbut) = str2num(nodeTag);
            iNumAbut = iNumAbut+1;
        end
        
        % deck nodes
        if iBay < nBay
            for j = 0:nGridSpanY

                x = bayDistance + j*LSegmX;

                % Generate nodes
                % deck nodes
                nodeTag = sprintf('%d', iTop,iBay,i,j);
                fprintf(fileId, 'node %s %f %f %f\n' , nodeTag, x, y, zDeck);
                
                if iBay == 0 && j ==0
                   deckNodeList(1,iNumDeck) =  str2num(nodeTag);
                   iNumDeck = iNumDeck+1;
                end
            end
        else
            j = 0;
            x = LBridge;
            nodeTag = sprintf('%d', iTop,iBay,i,j);
            fprintf(fileId, 'node %s %f %f %f\n' , nodeTag, x, y, zDeck);
            deckNodeList(1,iNumDeck) =  str2num(nodeTag);
            iNumDeck = iNumDeck+1;
        end
    end
end

%% generate column nodes
fprintf(fileId, '\n###################\n# Column nodes \n###################\n\n');

botColNodeList = zeros(1,(nBay-1)*nColumn);
topColNodeList = zeros(1,(nBay-1)*nColumn);
iNumBot = 1;
iNumTop = 1;

x = 0;
j = 0;
for iBay = 1:nBay-1
   x = x + LBay(iBay);
   
   iCol = 1;
   
  fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
  for i = 2:(nMiddleGridX+1):nGridBayX-1
       
       y = (-WBay/2 + LExit) + (iCol-1)*LColSpace;
       iCol = iCol+1;
       fprintf(fileId, '# i: %d\n', i);
       
       % node at the middle of foundation-ground side
       k = 11;
       z = 0;
       nodeTag = sprintf('%d', k,iBay,i,j);
       fprintf(fileId, 'node %s %f %f %f\n' , nodeTag, x, y, z);
       
       % node at the middle of foundation-foundation side
       k = 12;
       z = 0;
       nodeTag = sprintf('%d', k,iBay,i,j);
       fprintf(fileId, 'node %s %f %f %f\n' , nodeTag, x, y, z);
       
       % node below the column and at the top of foundation
       k = 13;
       z = DzFoot/2;
       nodeTag = sprintf('%d', k,iBay,i,j);
       fprintf(fileId, 'node %s %f %f %f\n' , nodeTag, x, y, z);
       botColNodeList(1,iNumBot) = str2num(nodeTag);
       iNumBot = iNumBot+1;
       
       % column nodes for defining segments
       for iSegm = 1:nSegmCol
           k = k+1;
           hSegmCol = HCol/nSegmCol;
           z = DzFoot/2 + iSegm*hSegmCol;
           
           nodeTag = sprintf('%d', k,iBay,i,j);
           fprintf(fileId, 'node %s %f %f %f\n' , nodeTag, x, y, z);
           
           if iSegm == nSegmCol
              topColNodeList(1,iNumTop) = str2num(nodeTag);
              iNumTop = iNumTop+1;
           end
       end
   end
end

%% Foundation and ground (below foundation) restraints
fprintf(fileId, '\n###################\n# Foundation Restraints\n###################\n\n');
j = 0;
for iBay = 1:nBay-1
  fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
  for i = 2:(nMiddleGridX+1):nGridBayX-1
      fprintf(fileId, '\n# i=%d\n', i);
      nodeTag = sprintf('%d', 11,iBay,i,j);
      fprintf(fileId, 'fix %s 1 1 1 1 1 1\n', nodeTag);
      
      nodeTag = sprintf('%d', 12,iBay,i,j);
      fprintf(fileId, 'fix %s 0 0 1 0 0 1\n', nodeTag);
  end
end

%% Restraints (1. Ground(near abutment) 2. Abutment 3. Deck end)
fprintf(fileId, '\n###################\n# Ground, Abutment and Deck ends Restraints\n###################\n\n');
for iBay = 0:nBay:nBay
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
    j =0;
    for i = 1:nGridBayX
        fprintf(fileId, '# i: %d\n', i);
        
        if i~= 1 && i~= nGridBayX
            % ground
            nodeTag = sprintf('%d', iGround,iBay,i,j);
            fprintf(fileId, 'fix %s 1 1 1 1 1 1\n', nodeTag);
            % abutment
            nodeTag = sprintf('%d', iAbut,iBay,i,j);
            fprintf(fileId, 'fix %s 0 0 1 1 1 1\n', nodeTag);
        end
        
        % deck
        nodeTag = sprintf('%d', iTop,iBay,i,j);
        fprintf(fileId, 'fix %s 0 0 1 0 0 0\n', nodeTag);
    end
end

%% Deck restraint
% Restrain rotational DOF against Z for longitudinal deck nodes
fprintf(fileId, '\n###################\n# Deck Restraints\n###################\n\n');

for iBay = 0:nBay-1
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
    
    for i = 1:nGridBayX
        fprintf(fileId, '\n# i = %d\n', i);
        masterNode = sprintf('%d', iTop,0,i,0);
        for j = 0:nGridSpanY
%             iNode = sprintf('%d', iTop,iBay,i,j);
            if j == nGridSpanY
                jNode = sprintf('%d', iTop,iBay+1,i,0);
            else
                jNode = sprintf('%d', iTop,iBay,i,j+1);
            end
            
            fprintf(fileId, 'equalDOF %s %s 6\n', masterNode, jNode);
            
        end
    end
end

%% Generate foundation elements
fprintf(fileId, '\n###################\n# Foundation elements\n###################\n\n');
footGeomTransf = 1;
fprintf(fileId, 'geomTransf Linear %d 0 1 0\n', footGeomTransf);

j = 0;
for iBay = 1:nBay-1
	fprintf(fileId, '# nBay=%d\n', iBay);
	for i = 2:(nMiddleGridX+1):nGridBayX-1
        eleTag = sprintf('%d', 12,iBay,i,j);
        iNode = sprintf('%d', 12,iBay,i,j);
        jNode = sprintf('%d', 13,iBay,i,j);
        fprintf(fileId, 'element elasticBeamColumn %s %s %s %f %f %f %f %f %f %d\n',eleTag, iNode, jNode, Ar, Er, Gr, Jr, Ir, Ir, footGeomTransf);
	end
end

%% column material
fprintf(fileId, '\n###################\n# Materials\n###################\n\n');

fprintf(fileId, 'source ../generic/unconfConcrete07.tcl\n');
fprintf(fileId, 'source ../generic/confCircleConcrete07.tcl\n');

unconfMatTag = 1;
fprintf(fileId, 'unconfConcrete07 %d %f %f %f\n', unconfMatTag, fc0Col, psiToUnit, unitToPsi);

confMatTag = 2;
fprintf(fileId, 'confCircleConcrete07 %d %f %f %f %f %f %f %f %f %f\n', confMatTag, fc0Col, psiToUnit, unitToPsi, nBar, dBar, dBarT, DCore, sHoop, fyh);

barMatTag = 3;
% fprintf(fileId, 'uniaxialMaterial ReinforcingSteel %d %f %f %f %f %f %f -GABuck 7 1 0.4 0.5 -CMFatigue 0.26 0.506 0.389\n',barMatTag, fys, fus, Es, Esh, esh, eult);

hardeningRatio = 0.01;
fprintf(fileId, 'uniaxialMaterial Steel02 %d %f %f %f\n',barMatTag, fys, Es, hardeningRatio);

%% column section
fprintf(fileId, '\n###################\n# Column sections\n###################\n\n');

GJ= JSec*Gd;
secTag = 1;
fprintf(fileId, 'source ../generic/circleSec.tcl\n');
fprintf(fileId, 'circleSec %d %d %d %d %f %f %f %d %f %d %d %d\n',secTag, barMatTag, confMatTag, unconfMatTag, GJ, DCol, DCore, nBar, dBar, numSubdivCirc, numSubdivRadCore, numSubdivRadCover);

%% column elements

colGeomTransf= 3;
fprintf(fileId, 'geomTransf PDelta %d 0 1 0\n',colGeomTransf);

colEleList = zeros(1,(nBay-1)*nColumn*nSegmCol);
colTopEleList = zeros(1,(nBay-1)*nColumn);
colBotEleList = zeros(1,(nBay-1)*nColumn);
iNum = 1; % number of element in colEleList array
iNumTop = 1; % number of element in colTopEleList and colBottEleList arrays
j = 0;
for iBay = 1:nBay-1
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
	for i = 2:(nMiddleGridX+1):nGridBayX-1
        fprintf(fileId, '\n# i = %d\n', i);
        
        % rigid element between column and deck
        eleTag = sprintf('%d', 13,iBay,i,j);
        iNode = sprintf('%d', iTop-1,iBay,i,j);
        jNode = sprintf('%d', iTop,iBay,i,j);
        fprintf(fileId, 'element elasticBeamColumn %s %s %s %f %f %f %f %f %f %d\n',eleTag, iNode, jNode, A1, E1, G1, J1, Iy1, Iz1, colGeomTransf);
        
        % column segments
        iCol = 50; indexNode = 13;
        for k = 1:nSegmCol
            eleTag = sprintf('%d', iCol,iBay,i,j);
            iNode = sprintf('%d', indexNode,iBay,i,j);
            jNode = sprintf('%d', indexNode+1,iBay,i,j);
            fprintf(fileId, 'element dispBeamColumn %s %s %s %d %d %d\n',eleTag, iNode, jNode, numIntgrPts, secTag, colGeomTransf);
            
            % store sample element and nodes for a column
            if iBay == 1 && i == 2
                if k == 1
                    colSampleBotNode = iNode;
                elseif  k == nSegmCol
                    columnSampleEle = eleTag;
                    colSampleTopNode = jNode;
                end
            end
            
            
            iCol = iCol+1; indexNode = indexNode+1;
            colEleList(1,iNum) = str2num(eleTag);
            iNum = iNum + 1;
            
            if k == 1 
                colBotEleList(1,iNumTop) = str2num(eleTag);
            elseif k == nSegmCol
                colTopEleList(1,iNumTop) = str2num(eleTag);
            end
        end
        
        iNumTop = iNumTop+1;
	end
end
%% Generate longitudinal deck elements
fprintf(fileId, '\n###################\n# Longitudinal deck elements \n###################\n\n');


geomTransfDeckL= 2;
fprintf(fileId, 'geomTransf Linear %d 0 0 1\n', geomTransfDeckL);

iMiddle = floor(nGridBayX/2) +1;
i = iMiddle;
for iBay = 0:nBay-1
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
    
    for j = 0:nGridSpanY
        eleTag = sprintf('%d',10,iBay,i,j);
        iNode = sprintf('%d', iTop,iBay,i,j);
        if j == nGridSpanY
            jNode = sprintf('%d', iTop,iBay+1,i,0);
        else
            jNode = sprintf('%d', iTop,iBay,i,j+1);
        end

        fprintf(fileId, 'element elasticBeamColumn %s %s %s %f %f %f %f %f %f %d\n',eleTag, iNode, jNode, Ad, Ed, Gd, Jd, Izd, Iyd, geomTransfDeckL);
    end
end

%% Generate transverse deck elements
fprintf(fileId, '\n###################\n# Transverse deck elements \n###################\n\n');

geomTransfDeckT= 4;
fprintf(fileId, 'geomTransf Linear %d 1 0 0\n', geomTransfDeckT);

for iBay = 0:nBay
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
    
    for i = 1:nGridBayX-1
        if (iBay < nBay)
            fprintf(fileId, '\n# i = %d\n', i);
            for j = 0:nGridSpanY
                eleTag = sprintf('%d',11,iBay,i,j);
                iNode = sprintf('%d', iTop,iBay,i,j);
                jNode = sprintf('%d', iTop,iBay,i+1,j);
                fprintf(fileId, 'element elasticBeamColumn %s %s %s %f %f %f %f %f %f %d\n',eleTag, iNode, jNode, Ar, Er, Gr, Jr, Ir, Ir, geomTransfDeckT);
            end
        else
            j = 0;
            eleTag = sprintf('%d',11,iBay,i,j);
            iNode = sprintf('%d', iTop,iBay,i,j);
            jNode = sprintf('%d', iTop,iBay,i+1,j);
            fprintf(fileId, 'element elasticBeamColumn %s %s %s %f %f %f %f %f %f %d\n',eleTag, iNode, jNode, Ar, Er, Gr, Jr, Ir, Ir, geomTransfDeckT);
        end
    end
end

%% Column masses

ACol=3.1415*DCol^2/4;
colMass= rhoConc*ACol*HCol;
massEnds= colMass/6;
massMiddle= colMass/3;

fprintf(fileId, '\n###################\n# Column mass \n###################\n\n');

j = 0;
for iBay = 1:nBay-1
   iCol = 1;
   
  fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
  for i = 2:(nMiddleGridX+1):nGridBayX-1
      fprintf(fileId, '\n# i = %d\n', i);
      k = 13;
      for iSegm = 1:nSegmCol+1
          
          if (iSegm == 1 || iSegm ==nSegmCol+1)
              mass = massEnds;
          else
              mass = massMiddle;
          end
          
          nodeTag = sprintf('%d', k,iBay,i,j);
          fprintf(fileId, 'mass %s %f %f %f 1.e-12 1.e-12 1.e-12\n' , nodeTag, mass, mass, mass);
          k = k+1;
       end
   end
end


%% Deck masses

LExitRatio = LExit/WBay;
LMainBayRatio = LColSpace/WBay;

% array of mass for each span
massDeckSpan=  massFactor*(ADeck*rhoDeck)*LBay;

% for test
totalMassTest=  massFactor*(ADeck*rhoDeck)*LBridge;

fprintf(fileId, '\n###################\n# Deck mass \n###################\n\n');

totalMass = 0.;
i = iMiddle;

for iBay = 0:nBay-1
    
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
    for j = 0:nGridSpanY
        
        if ~(iBay == 0 && j == 0)
            
            if (iBay == 0 && j == 1) || (iBay == nBay-1 && j == nGridSpanY)
                fprintf(fileId, '\n#j = %d  , type 2\n',j);
                mass = 1.5*massDeckSpan(iBay+1)/(nGridSpanY+1);
                
            else
                if j == 0
                    fprintf(fileId, '\n#j = %d  , type 6\n',j);
                    % type 6: mass for for the node between two spans
                    massPreviousSpan = massDeckSpan(iBay)/(nGridSpanY+1)/2;
                    massThisSpan = massDeckSpan(iBay+1)/(nGridSpanY+1)/2;
                    mass = massPreviousSpan + massThisSpan;
                else
                     fprintf(fileId, '\n#j = %d  , type 4\n',j);
                   % type 4: mass for middle nodes (not corners)
                    mass = massDeckSpan(iBay+1)/(nGridSpanY+1);
                end
            end
            
            nodeTag = sprintf('%d', iTop,iBay,i,j);
            fprintf(fileId, 'mass %s %f %f %f 1.e-12 1.e-12 1.e-12\n' , nodeTag, mass, mass, mass);
            totalMass = totalMass + mass;
        end
    end
end
%% Foundation masses
fprintf(fileId, '\n###################\n# Foundation mass\n###################\n\n');

j = 0;
for iBay = 1:nBay-1
	fprintf(fileId, '# nBay=%d\n', iBay);
	for i = 2:(nMiddleGridX+1):nGridBayX-1
        nodeTag = sprintf('%d', 12,iBay,i,j);
        fprintf(fileId, 'mass %s %f %f %f %f %f %f\n',nodeTag, massf, massf, massf, massxxf, massyyf, masszzf);
	end
end

%% Abutment materials and elements
fprintf(fileId, '\n###################\n# Abutment materials and elements\n###################\n\n');

% Passive Soil Contribution each Node of Abutment in Longitudinal Direction

hyperMatTag = 10;
fprintf(fileId, 'uniaxialMaterial HyperbolicGapMaterial %d %f %f %f %f %f\n', hyperMatTag, facSpring*Kmax, facSpring*Kmax, 0.7, facSpring*-Fult, -0.00001);

% Pile Portation each node of abutment 

pileMatTag = 11;
fprintf(fileId, 'uniaxialMaterial Hysteretic %d %f %f %f %f %f %f %f %f %f %f %f %f 0.75 0.5 0.0 0.0 0.1\n', pileMatTag, s1Pile, e1Pile, s2Pile, e2Pile, s3Pile, e3Pile, -s1Pile, -e1Pile, -s2Pile, -e2Pile, -s3Pile, -e3Pile);

% Combine soil and piels parallel in longitudinal direction
abutMatTag = 12;
fprintf(fileId, 'uniaxialMaterial Parallel %d %d %d\n', abutMatTag, hyperMatTag, pileMatTag);

abutEleList = zeros(1,2*(nGridBayX-2));
iNum = 1;
for iBay = 0:nBay:nBay
    fprintf(fileId, '\n# iBay= %d\n', iBay);
    for i = 2:nGridBayX-1
        j = 0;
        eleTag = sprintf('%d',14,iBay,i,j);
        iNode = sprintf('%d',iGround,iBay,i,j);
        jNode = sprintf('%d',iAbut,iBay,i,j);
        
        if iBay == 0
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d -dir 1 2\n', eleTag,iNode, jNode,abutMatTag,pileMatTag);
        elseif iBay == nBay
%             fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d -dir 1 2\n', eleTag,iNode, jNode,abutMatTag,pileMatTag);
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d -dir 1 2 -orient -1 0 0 0 -1 0\n', eleTag,iNode, jNode,abutMatTag,pileMatTag);
        end
                
        abutEleList(1,iNum) = str2num(eleTag);
        iNum = iNum+1;
    end
end

%% Bearing and impact materials and elements
fprintf(fileId, '\n###################\n# Bearing and impact materials and elements\n###################\n\n');

% bearing material
bearingMatTag = 13;
fprintf(fileId, 'uniaxialMaterial Steel01 %d %f %f 0.0\n', bearingMatTag, QyBear, K1Bear);

% impact material
Kh= 25000 * kipsToKn * inToM^(-3./2);
deltaE=  Kh * deltaM^(nImpact+1) * (1-eImpact^2) / (nImpact+1);
Keff= Kh*sqrt(deltaM);
deltaY= aImpact*deltaM;
K1= (Keff + deltaE/(aImpact*deltaM^2))*facSpring;
K2= (Keff - deltaE/((1-aImpact)*deltaM^2))*facSpring;

f1 = K1*deltaY;
f2 = 100.*K2*deltaM;

% impactMatTag = 14;
% fprintf(fileId, 'uniaxialMaterial ImpactMaterial %d %f %f %f %f\n',impactMatTag, K1, K2, -deltaY, -gap);

gapMatTag1 = 18;
fprintf(fileId, 'uniaxialMaterial ElasticPPGap %d %f %f %f\n', gapMatTag1, K1, -f1, -gap);
gapMatTag2 = 19;
fprintf(fileId, 'uniaxialMaterial ElasticPPGap %d %f %f %f\n', gapMatTag2, K2, -f2, -(gap+deltaY));
parMatTag = 20;
fprintf(fileId, 'uniaxialMaterial Parallel %d %d %d\n', parMatTag, gapMatTag1, gapMatTag2);

% shear key material
extKeyMatTag = 21;
fprintf(fileId, 'uniaxialMaterial Hysteretic %d %f %f %f %f %f %f %f %f %f %f %f %f 1.0 0.01 0.0 0.0 0.0\n',extKeyMatTag, s1Key/2, e1Key, s2Key/2, e2Key, s3Key/2, e3Key, -s1Key/2, -e1Key, -s2Key/2, -e2Key, -s3Key/2, -e3Key);
% matTag2 = 22;
% fprintf(fileId, 'uniaxialMaterial ElasticPPGap %d %f %f %f\n', matTag2, 1000*s1Key/e1Key, -1000*s1Key, 0);
% extKeyMatTag = 15;
% fprintf(fileId, 'uniaxialMaterial Series %d %d %d\n', extKeyMatTag, matTag1, matTag2);




bearingEleList = zeros(1,nGridBayX-2);
% keyEleList = zeros(1,nGridBayX-2);
keyEleList = zeros(1,4);
iNum1 = 1;
iNum2 = 1;

for iBay = 0:nBay:nBay
    fprintf(fileId, '\n# ----------------\n# nBay=%d\n# ----------------\n', iBay);
    for i = 2:nGridBayX-1
        fprintf(fileId, '\n# i= %d\n', i);
        j = 0;
        iNode = sprintf('%d',iAbut,iBay,i,j);
        jNode = sprintf('%d',iTop,iBay,i,j);
        
        % bearing elements
        eleTag = sprintf('%d',15,iBay,i,j);
        
        if iBay == 0
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d -dir 1 2\n', eleTag, iNode, jNode, bearingMatTag, bearingMatTag);
        elseif iBay == nBay
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d -dir 1 2\n', eleTag, iNode, jNode, bearingMatTag, bearingMatTag);
%             fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d -dir 1 2 -orient -1 0 0 0 -1 0\n', eleTag, iNode, jNode, bearingMatTag, bearingMatTag);
        end
        
        bearingEleList(1,iNum1) = str2num(eleTag);
        iNum1 = iNum1+1;
        
        % impact elements
        eleTag = sprintf('%d',16,iBay,i,j);
%         fprintf(fileId, 'element zeroLength %s %s %s -mat %d -dir 1\n', eleTag, iNode, jNode, impactMatTag);
        
        if iBay == 0
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d -dir 1\n', eleTag, iNode, jNode, parMatTag);
        elseif iBay == nBay
%             fprintf(fileId, 'element zeroLength %s %s %s -mat %d -dir 1\n', eleTag, iNode, jNode, parMatTag);
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d -dir 1 -orient -1 0 0 0 -1 0\n', eleTag, iNode, jNode, parMatTag);
        end

        
%         % shear key elements
        if (i==2)
            eleTag = sprintf('%d',17,iBay,i,j);
            node1=iNode;
            node2=jNode;
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d -dir 2\n', eleTag, node1, node2, extKeyMatTag);
            keyEleList(1,iNum2) = str2num(eleTag);
            iNum2 = iNum2+1;
        elseif (i==nGridBayX-1)
            node1=iNode;
            node2=jNode;
            eleTag = sprintf('%d',17,iBay,i,j);
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d -dir 2\n', eleTag, node1, node2, extKeyMatTag);
            keyEleList(1,iNum2) = str2num(eleTag);
            iNum2 = iNum2+1;
        end
    end
end

%% Materials and elements for foundations
fprintf(fileId, '\n###################\n# Materials and elements for foundations\n###################\n\n');

% Translational material
footMatTagT = 16;
fprintf(fileId, 'uniaxialMaterial Elastic %d %f\n', footMatTagT, KGh);

% Rotational material
footMatTagR = 17;
fprintf(fileId, 'uniaxialMaterial Elastic %d %f\n', footMatTagR, KGr);

foundEleList = zeros(1,(nBay-1)*nColumn);
iNum = 1;
j = 0;
for iBay = 1:nBay-1
	fprintf(fileId, '# nBay=%d\n', iBay);
    for i = 2:(nMiddleGridX+1):nGridBayX-1
        eleTag = sprintf('%d', 18,iBay,i,j);
        iNode = sprintf('%d', 11,iBay,i,j);
        jNode = sprintf('%d', 12,iBay,i,j);
        foundEleList(1,iNum) = str2num(eleTag);
        iNum = iNum+1;
        if (isBaseFixed)
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d %d %d %d %d -dir 1 2 3 4 5 6\n', eleTag, iNode, jNode, rigidMatTag, rigidMatTag, rigidMatTag, rigidMatTag, rigidMatTag, rigidMatTag);
        else
            fprintf(fileId, 'element zeroLength %s %s %s -mat %d %d %d %d -dir 1 2 4 5\n', eleTag, iNode, jNode, footMatTagT, footMatTagT, footMatTagR, footMatTagR);
        end
    end
end

%% Gravity loads
fprintf(fileId, '\n###################\n# Gravity loads\n###################\n\n');

WCorner = LExit+LColSpace/2;
WMiddle = LColSpace;
LBridge = sum(LBay);
totalDeckLoad = (rhoDeck*g)*(ADeck*LBridge);

totalLoad = 0;
fprintf(fileId, 'pattern Plain 1 "Linear" {\n');
for iBay=0:nBay
    fprintf(fileId,'\n\t# iBay: %d\n', iBay);
    
    %% column loads
    if iBay > 0 && iBay < nBay
        LxTributary = LBay(iBay)/2 + LBay(iBay+1)/2;
        cornerColLoad = totalDeckLoad*(LxTributary/LBridge)*(WCorner/WBay);
        middleColLoad = totalDeckLoad*(LxTributary/LBridge)*(WMiddle/WBay);

        for i=2:(nMiddleGridX+1):nGridBayX-1

            if i == 2 || i == nGridBayX-1
                load = -cornerColLoad;
            else
                load = -middleColLoad;
            end
            totalLoad = totalLoad + load;
            j = 0;
            nodeTag = sprintf('%d', iTop, iBay, i, j);
            fprintf(fileId, '\tload %s 0.0 0.0 %f 0.0 0.0 0.0\n',nodeTag, load);
        end
    end
    
    %% loads on the abutment and deck connection
    
    if iBay == 0 || iBay == nBay
        
        if iBay == 0
            LxTributary = LBay(iBay+1)/2;
        elseif iBay == nBay
            LxTributary = LBay(iBay)/2;
        end
        

        for i=2:nGridBayX-1
            if i == 2 || i == nGridBayX-1
                LyTributary = LExit + LColSpace/(nMiddleGridX+1)/2;
                load = -totalDeckLoad*(LxTributary/LBridge)*(LyTributary/WBay);
            else
                LyTributary = LColSpace/(nMiddleGridX+1);
                load = -totalDeckLoad*(LxTributary/LBridge)*(LyTributary/WBay);
            end
            
            totalLoad = totalLoad + load;

            j = 0;
            nodeTag = sprintf('%d', iTop, iBay, i, j);
            fprintf(fileId, '\tload %s 0.0 0.0 %f 0.0 0.0 0.0\n',nodeTag, load);
        end
    end
end
fprintf(fileId, '}\n');

fprintf(fileId, '\n###################\n# Perform gravity analysis\n###################\n\n');

fprintf(fileId, 'wipeAnalysis\n');
fprintf(fileId, 'system BandGeneral\n');
fprintf(fileId, 'test NormDispIncr 1.e-6 100\n');
fprintf(fileId, 'algorithm Newton\n');
fprintf(fileId, 'integrator LoadControl 0.1\n');
fprintf(fileId, 'numberer RCM\n');
fprintf(fileId, 'constraints Penalty 9e15 9e15\n');
fprintf(fileId, 'analysis Static\n' );
fprintf(fileId, 'analyze 10\n');
fprintf(fileId, 'loadConst -time 0.0\n');

%% calculate periods
fprintf(fileId, '\n###################\n# Calculate periods\n###################\n\n');

for i = 1:nPeriods
   fprintf(fileId, 'puts "T%d= [expr 2*3.1415/sqrt([lindex [eigen %d] %d])]"\n', i, i, i-1);
 
end

%% display model
% fprintf(fileId, '\n###################\n# Display model\n###################\n\n');
% fprintf(fileId, 'if {![info exist displayModel]} {set displayModel 1}\n');
% fprintf(fileId, 'if {$displayModel == 1} {source ../generic/showModel.tcl; after 2000}\n');

%% close file
fclose(fileId);

%% generate tcl file for recorders
% sample zero length elements
iBay=0; i=2; j=0;
abutSampleEleLeft = sprintf('%d',14,iBay,i,j);
bearSampleEleLeft = sprintf('%d',15,iBay,i,j);
impactSampleEleLeft = sprintf('%d',16,iBay,i,j);
keySampleEleLeft = sprintf('%d',17,iBay,i,j);

iBay=3; i=2; j=0;
abutSampleEleRight = sprintf('%d',14,iBay,i,j);
bearSampleEleRight = sprintf('%d',15,iBay,i,j);
impactSampleEleRight = sprintf('%d',16,iBay,i,j);
keySampleEleRight = sprintf('%d',17,iBay,i,j);

% sample bay elements
i = floor(nGridBayX/2+1); j = floor(nGridSpanY/2+1); 
iBay = 0; bay1SampleNode = sprintf('%d', iTop,iBay,i,j);
iBay = 1; bay2SampleNode = sprintf('%d', iTop,iBay,i,j);
iBay = 2; bay3SampleNode = sprintf('%d', iTop,iBay,i,j);
% iBay = 3; bay4SampleNode = sprintf('%d', iTop,iBay,i,j);

% column sample element and nodes

generateTclFile_noEnergy
disp('bridge built');

%% Run model using opensees
command = sprintf ('C:/tcleditor/bin/OpenSees.exe ../%s/%s', modelFolder, 'model.tcl');
status = system(command);
