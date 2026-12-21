function [strokes, info] = image_to_strokes(imageFile, varargin)
%IMAGE_TO_STROKES Convertit une image en traits pour le bras qui dessine (projet 01).
%
%   strokes = image_to_strokes('logo.png')
%   strokes = image_to_strokes('photo.jpg', 'Levels', [0.3 0.5 0.7])
%   image_to_strokes('logo.png', 'Output', 'logo.txt')   écrit les commandes path du pilote
%   simulate_arm(image_to_strokes('logo.png'))           simule le dessin en 3D
%
%   Les contours de l’image, c’est-à-dire ses lignes d’égale luminosité comme les
%   courbes de niveau d’une carte, deviennent des traits en millimètres. Ils sont
%   ajustés à la zone de dessin, simplifiés, ordonnés pour limiter les déplacements
%   stylo levé, puis découpés en traits de 160 points au plus, la limite du pilote.
%
%   Options, par paires nom-valeur :
%     'Levels', 0.75             seuils de luminosité entre 0 (noir) et 1 (blanc) ;
%                                un seul seuil suffit pour un logo à aplats de couleur
%     'ToleranceMm', 0.1         écart maximal toléré par la simplification
%     'MinLengthMm', 1.5         longueur minimale d’un trait conservé
%     'Zone', [-50 50 57 122]    zone de dessin [xmin xmax ymin ymax] en mm
%     'MarginMm', 2              marge laissée à l’intérieur de la zone
%     'MaxPixels', 1500          taille maximale analysée (plus grand côté, en pixels)
%     'Start', [0 90]            position du stylo avant le dessin, pour ordonner les traits
%     'Output', ''               fichier de commandes path à écrire
%     'Preview', false           affiche les traits obtenus
%
%   info résume le résultat : nombre de traits et de points, longueur à tracer,
%   déplacements stylo levé et échelle en mm par pixel. Lit les formats d’imread
%   (PNG, JPEG, BMP, TIFF…), sans boîte à outils. MATLAB ne lit pas le WebP :
%   convertir d’abord l’image en PNG.

%   SPDX-FileCopyrightText: 2026 Rodrigue GASORE
%   SPDX-License-Identifier: GPL-3.0-or-later

    opts = parseOptions(varargin);
    gray = loadGray(imageFile, opts.MaxPixels);
    contours = extractContours(gray, opts.Levels);
    if isempty(contours)
        error('image_to_strokes:empty', 'Aucun contour trouvé : essayer d’autres valeurs de Levels.');
    end
    [contours, mmPerPixel] = fitToZone(contours, opts.Zone, opts.MarginMm);
    strokes = cell(1, 0);
    for k = 1:numel(contours)
        simplified = simplifyLine(contours{k}, opts.ToleranceMm);
        if size(simplified, 1) >= 2 && pathLength(simplified) >= opts.MinLengthMm
            strokes{end + 1} = simplified; %#ok<AGROW>
        end
    end
    if isempty(strokes)
        error('image_to_strokes:empty', 'Tous les contours sont plus courts que MinLengthMm.');
    end
    strokes = orderStrokes(strokes, opts.Start);
    % Un trait de plus de 160 points serait refusé par le pilote : on le découpe.
    strokes = splitStrokes(strokes, 160);
    info = summarize(strokes, opts.Start, mmPerPixel);
    fprintf(['Image convertie : %d traits, %d points, %.0f mm à tracer, %.0f mm stylo levé, ' ...
             '%.3f mm par pixel.\n'], info.strokes, info.points, info.drawnMm, info.travelMm, mmPerPixel);
    if ~isempty(opts.Output)
        writeCommands(strokes, opts.Output, imageFile);
        fprintf('Commandes écrites dans %s\n', opts.Output);
    end
    if opts.Preview
        previewStrokes(strokes, opts.Zone);
    end
end

function opts = parseOptions(args)
    opts = struct('Levels', 0.75, 'ToleranceMm', 0.1, 'MinLengthMm', 1.5, ...
                  'Zone', [-50 50 57 122], 'MarginMm', 2, 'MaxPixels', 1500, ...
                  'Start', [0 90], 'Output', '', 'Preview', false);
    if mod(numel(args), 2) ~= 0
        error('image_to_strokes:options', 'Les options vont par paires nom-valeur.');
    end
    names = fieldnames(opts);
    for k = 1:2:numel(args)
        key = args{k};
        if isstring(key)
            key = char(key);
        end
        match = names(strcmpi(names, key));
        if isempty(match)
            error('image_to_strokes:options', 'Option inconnue : %s.', key);
        end
        value = args{k + 1};
        if isstring(value)
            value = char(value);
        end
        opts.(match{1}) = value;
    end
    if ~isnumeric(opts.Levels) || isempty(opts.Levels) || any(opts.Levels <= 0 | opts.Levels >= 1)
        error('image_to_strokes:options', 'Levels attend des seuils strictement entre 0 et 1.');
    end
    if ~(isnumeric(opts.Zone) && numel(opts.Zone) == 4 && opts.Zone(1) < opts.Zone(2) && opts.Zone(3) < opts.Zone(4))
        error('image_to_strokes:options', 'Zone attend [xmin xmax ymin ymax] en mm.');
    end
end

function gray = loadGray(imageFile, maxPixels)
    [pixels, map, alpha] = imread(imageFile);
    if ~isempty(map)
        pixels = ind2rgb(pixels, map);
    end
    pixels = toUnit(pixels);
    if size(pixels, 3) >= 3
        gray = 0.2989 * pixels(:, :, 1) + 0.5870 * pixels(:, :, 2) + 0.1140 * pixels(:, :, 3);
    else
        gray = pixels(:, :, 1);
    end
    if ~isempty(alpha)
        opacity = toUnit(alpha);
        gray = gray .* opacity + (1 - opacity);  % fond transparent = papier blanc
    end
    % Réduction par moyenne de blocs : assez de détails pour un dessin de 100 mm.
    factor = ceil(max(size(gray)) / maxPixels);
    if factor > 1
        rows = floor(size(gray, 1) / factor) * factor;
        cols = floor(size(gray, 2) / factor) * factor;
        blocks = reshape(gray(1:rows, 1:cols), factor, rows / factor, factor, cols / factor);
        gray = reshape(mean(mean(blocks, 1), 3), rows / factor, cols / factor);
    end
    % Bord blanc d’un pixel : les contours qui touchent le bord se referment.
    padded = ones(size(gray) + 2);
    padded(2:end - 1, 2:end - 1) = gray;
    gray = padded;
end

function values = toUnit(values)
    if isinteger(values)
        values = double(values) / double(intmax(class(values)));
    else
        values = double(values);
    end
end

function contours = extractContours(gray, levels)
    contours = cell(1, 0);
    for level = levels(:).'
        matrix = contourc(gray, [level level]);
        k = 1;
        % contourc renvoie, pour chaque contour, un en-tête [niveau ; nombre de points]
        % suivi des points (x = colonne, y = ligne de l’image).
        while k < size(matrix, 2)
            count = matrix(2, k);
            contours{end + 1} = matrix(:, k + 1:k + count).'; %#ok<AGROW>
            k = k + count + 1;
        end
    end
end

function [contours, mmPerPixel] = fitToZone(contours, zone, marginMm)
    allPoints = vertcat(contours{:});
    lowest = min(allPoints, [], 1);
    highest = max(allPoints, [], 1);
    span = max(highest - lowest, eps);
    widthMm = zone(2) - zone(1) - 2 * marginMm;
    heightMm = zone(4) - zone(3) - 2 * marginMm;
    mmPerPixel = min(widthMm / span(1), heightMm / span(2));  % proportions conservées
    centerPixel = (lowest + highest) / 2;
    centerMm = [mean(zone(1:2)), mean(zone(3:4))];
    for k = 1:numel(contours)
        points = contours{k};
        % Le haut de l’image va au fond de la zone, comme sur la page du téléphone.
        contours{k} = [centerMm(1) + (points(:, 1) - centerPixel(1)) * mmPerPixel, ...
                       centerMm(2) - (points(:, 2) - centerPixel(2)) * mmPerPixel];
    end
end

function simplified = simplifyLine(points, toleranceMm)
    % Ramer-Douglas-Peucker : chaque sommet gardé coûte un arrêt du bras.
    count = size(points, 1);
    if count <= 2
        simplified = points;
        return
    end
    keep = false(count, 1);
    keep([1 count]) = true;
    pending = [1 count];
    while ~isempty(pending)
        first = pending(end, 1);
        last = pending(end, 2);
        pending(end, :) = [];
        if last - first < 2
            continue
        end
        [distance, index] = farthestPoint(points, first, last);
        if distance > toleranceMm
            keep(index) = true;
            pending(end + 1, :) = [first index]; %#ok<AGROW>
            pending(end + 1, :) = [index last]; %#ok<AGROW>
        end
    end
    simplified = points(keep, :);
end

function [distance, index] = farthestPoint(points, first, last)
    a = points(first, :);
    b = points(last, :);
    inner = points(first + 1:last - 1, :);
    ab = b - a;
    lengthAb = hypot(ab(1), ab(2));
    if lengthAb < eps
        % Boucle fermée : distance au point de départ.
        gaps = hypot(inner(:, 1) - a(1), inner(:, 2) - a(2));
    else
        gaps = abs(ab(1) * (inner(:, 2) - a(2)) - ab(2) * (inner(:, 1) - a(1))) / lengthAb;
    end
    [distance, offset] = max(gaps);
    index = first + offset;
end

function total = pathLength(points)
    total = sum(hypot(diff(points(:, 1)), diff(points(:, 2))));
end

function ordered = orderStrokes(strokes, start)
    % Plus proche voisin : on enchaîne avec le trait le plus proche du stylo.
    remaining = strokes;
    ordered = cell(1, 0);
    position = start(:).';
    while ~isempty(remaining)
        bestCost = inf;
        best = 1;
        bestStroke = remaining{1};
        for k = 1:numel(remaining)
            stroke = remaining{k};
            if isClosed(stroke)
                % Boucle fermée : on peut commencer à n’importe quel sommet.
                gaps = hypot(stroke(1:end - 1, 1) - position(1), stroke(1:end - 1, 2) - position(2));
                [cost, i] = min(gaps);
                candidate = [stroke(i:end - 1, :); stroke(1:i, :)];
            else
                toStart = hypot(stroke(1, 1) - position(1), stroke(1, 2) - position(2));
                toEnd = hypot(stroke(end, 1) - position(1), stroke(end, 2) - position(2));
                if toEnd < toStart
                    cost = toEnd;
                    candidate = flipud(stroke);
                else
                    cost = toStart;
                    candidate = stroke;
                end
            end
            if cost < bestCost
                bestCost = cost;
                best = k;
                bestStroke = candidate;
            end
        end
        ordered{end + 1} = bestStroke; %#ok<AGROW>
        position = bestStroke(end, :);
        remaining(best) = [];
    end
end

function closed = isClosed(points)
    closed = size(points, 1) > 3 && hypot(points(1, 1) - points(end, 1), points(1, 2) - points(end, 2)) < 1e-9;
end

function pieces = splitStrokes(strokes, maxPoints)
    pieces = cell(1, 0);
    for k = 1:numel(strokes)
        stroke = strokes{k};
        first = 1;
        while true
            last = min(first + maxPoints - 1, size(stroke, 1));
            pieces{end + 1} = stroke(first:last, :); %#ok<AGROW>
            if last >= size(stroke, 1)
                break
            end
            first = last;  % le morceau suivant repart du dernier point tracé
        end
    end
end

function info = summarize(strokes, start, mmPerPixel)
    drawnMm = 0;
    travelMm = 0;
    points = 0;
    position = start(:).';
    for k = 1:numel(strokes)
        stroke = strokes{k};
        travelMm = travelMm + hypot(stroke(1, 1) - position(1), stroke(1, 2) - position(2));
        drawnMm = drawnMm + pathLength(stroke);
        points = points + size(stroke, 1);
        position = stroke(end, :);
    end
    info = struct('strokes', numel(strokes), 'points', points, 'drawnMm', drawnMm, ...
                  'travelMm', travelMm, 'mmPerPixel', mmPerPixel);
end

function writeCommands(strokes, filePath, imageFile)
    fid = fopen(filePath, 'w', 'n', 'UTF-8');
    if fid < 0
        error('image_to_strokes:output', 'Impossible d’écrire %s.', filePath);
    end
    closer = onCleanup(@() fclose(fid));
    [~, name, extension] = fileparts(imageFile);
    fprintf(fid, '# Traits de %s%s, générés par image_to_strokes.m : une commande path par trait.\n', ...
            name, extension);
    for k = 1:numel(strokes)
        values = strokes{k}.';
        fprintf(fid, 'path%s\n', sprintf(' %.1f', values(:)));
    end
end

function previewStrokes(strokes, zone)
    fig = figure('Name', 'Traits obtenus', 'NumberTitle', 'off', 'Color', 'w');
    try
        theme(fig, 'light');
    catch
    end
    ax = axes('Parent', fig);
    hold(ax, 'on');
    plot(ax, zone([1 2 2 1 1]), zone([3 3 4 4 3]), '-', 'Color', [0.2 0.5 0.85]);
    for k = 1:numel(strokes)
        plot(ax, strokes{k}(:, 1), strokes{k}(:, 2), '-', 'Color', [0.05 0.25 0.62], 'LineWidth', 1);
    end
    axis(ax, 'equal');
    box(ax, 'on');
    xlabel(ax, 'x (mm)');
    ylabel(ax, 'y (mm)');
    title(ax, sprintf('%d traits à dessiner', numel(strokes)));
end
