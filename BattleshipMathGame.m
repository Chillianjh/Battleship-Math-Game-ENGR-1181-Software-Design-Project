function BattleshipMathGame()
    % BattleshipMathGame
    
    
    clc;        % Clears the Command Window text
    clear;      % Clears all variables from memory
    close all;  % Closes any open figure windows

    
    % Suppress warnings: Stops MATLAB from complaining about image formats
    warning('off','all');

    % TRY: Attempt to execute the following code
    % If SUCCESS: Run normally and skip the 'catch' block
    % If ERROR: Stop immediately and jump to 'catch' (prevents crash)
    try
        % Attempt to load the graphics tool with 84x84 pixel tiles
        my_scene = simpleGameEngine('Battleship.png', 84, 84);
    catch
        % If the file is missing, stop the program and show a red error message
        error('Could not load simpleGameEngine or Battleship.png. Make sure they are in the current folder.');
    end

    %SPRITE CONSTANTS
    % Giving names to numbers so we don't have to remember that "2" means "Water"
    Sprites.BLANK = 1;      % Empty/Black tile
    Sprites.WATER = 2;      % Blue water tile
    Sprites.SHIP_LEFT = 3;  % Left end of a ship
    Sprites.SHIP_HORIZ = 4; % Middle of a horizontal ship
    Sprites.SHIP_RIGHT = 5; % Right end of a ship
    Sprites.SHIP_TOP = 6;   % Top end of a vertical ship
    Sprites.SHIP_VERT = 7;  % Middle of a vertical ship
    Sprites.SHIP_BOT = 8;   % Bottom end of a vertical ship
    Sprites.HIT = 9;        % Red explosion
    Sprites.MISS = 10;      % White splash

    % SHIP DEFINITIONS
    % Define the 5 ships, their sizes, and their ID numbers.
    Ships.names = {'Carrier', 'Battleship', 'Submarine', 'Cruiser', 'PT Boat'};
    Ships.lengths = [5, 4, 3, 3, 2];
    Ships.ids = 1:5;

    % MAIN PROGRAM LOOP
    % This keeps the game running so we can play again after finishing.
    % Without this loop, the program would run once, finish the game, and then stop completely.
    while true
        
        % MAIN MENU 
        % Shows a popup button menu. 'choice' will be 1, 2, or 3.
        choice = menu('Battleship: Math Edition', 'Play Game', 'Instructions', 'Exit');
        
        % If user picked 'Exit' (3) or closed the window (0)...
        if choice == 3 || choice == 0
            close all;  % Close the graphics window.
            break;      % Break out of the 'while' loop to stop the code.
            
        % If user picked 'Instructions' (2)...
        elseif choice == 2
            ShowInstructions(); % Call the function that shows the help popup.
            continue;           % Restart the loop immediately (go back to menu).
        end
        
        %GAME SETUP PHASE
        
        % Initialize (Logic Grids)
        player_board_logic = zeros(10, 10); % 10x10 grid of zeros for your ships
        cpu_board_logic = Setup();          % Calls external file to hide CPU ships
        
        % Initialize Shot History
        player_shots = zeros(10, 10); % Tracks where you have fired
        cpu_shots = zeros(10, 10);    % Tracks where CPU has fired
        
        % Tracker for sunk ships (Start with 5 'false' values)
        cpu_ships_sunk = false(1, 5);
        
        % Initialize (Visual Board)
        % Create a 10x21 grid of Water sprites.
        display_board = Sprites.WATER * ones(10, 21);
        
        % Make the middle column (11) blank to act as a divider
        display_board(:, 11) = Sprites.BLANK;
        
        % Draw the initial water scene to the window
        drawScene(my_scene, display_board);
        title('Place Your Ships!'); % Sets the text at the top
        
        % PLAYER SHIP PLACEMENT
        % 1. TRY: Run the interactive function to place ships
        % 2. CATCH: If an error occurs (like the window closing mid-setup), stop
        % 3. BREAK: Exit the game loop cleanly to prevent a crash
        try
            % Run the function to let player click and place ships.
            % Runs the PlacePlayerShips to handle user clicks, then saves the 
            % resulting ship positions into your board variables.
            [player_board_logic, display_board] = PlacePlayerShips(my_scene, display_board, player_board_logic, Ships, Sprites);
        catch
            % If something crashes (like closing the window), stop safely.
            disp('Game window closed during setup.');
            break;
        end
        
        % Change title to indicate combat mode.
        title('Battle Start! Click Right Board to Attack.');
        pause(1); % Wait 1 second so user gets ready.
        
        % MAIN GAMEPLAY LOOP
        game_over = false;  % Flag to keep the battle going.
        player_turn = true; % Player goes first.
        
        % Create a transparent layer for showing Hits/Misses on top of ships.
        hit_miss_layer = Sprites.BLANK * ones(10, 21); 
        
        % Keep looping until someone wins or loses
        % Keeps running turn after turn until the 'game_over' flag becomes true
        while ~game_over
            
            if player_turn
                %PLAYER TURN
                title('Your Turn! Click enemy waters.');
                
                % Safety check: Get mouse click.
                try
                    [r, c] = getMouseInput(my_scene);
                catch
                    disp('Game window closed.');
                    return; % Stop the function completely.
                end
                
                % Valid click check: Did they click the Right Board (columns 12-21)?
                if c <= 11
                    continue; % If they clicked the left side, ignore it and restart loop.
                end
                
                % Convert visual column (12-21) to math column (1-10).
                target_c_logic = c - 11; 
                
                % History Check: Did we already shoot here?
                if player_shots(r, target_c_logic) ~= 0
                    title('You already shot there! Try again.');
                    pause(1);
                    continue; % Restart loop to let them click again.
                end
                
                % HIT DETECTION
                % Look at the hidden CPU board to see if there is a ship ID there
                ship_id_hit = cpu_board_logic(r, target_c_logic);
                
                if ship_id_hit > 0
                    % WE HIT SOMETHING! Trigger the Math Problem
                    correct_math = DoMathChallenge();
                    
                    if correct_math
                        % If math is correct -> Register the HIT
                        player_shots(r, target_c_logic) = 2; % 2 means HIT
                        hit_miss_layer(r, c) = Sprites.HIT;  % Show red dot
                        title('Correct! DIRECT HIT!');
                        
                        % Check if this hit sunk the ship completely.
                        [is_sunk, ship_name] = CheckIfSunk(player_shots, cpu_board_logic, ship_id_hit, Ships);
                        
                        if is_sunk
                            cpu_ships_sunk(ship_id_hit) = true; % Mark as sunk
                            % Play the blinking animation
                            AnimateSinking(my_scene, display_board, hit_miss_layer, r, c, Sprites);
                            msgbox(['You sank the enemy ' ship_name '!'], 'BOOM!');
                        end
                    else
                        % If math is WRONG -> It counts as a Miss visually.
                        hit_miss_layer(r, c) = Sprites.MISS;
                        msgbox('Wrong answer! The shot went wide! You can try again next turn.', 'Miss!');
                        % Note: We do NOT update player_shots, so they can try this spot again later.
                    end
                else
                    % WE HIT WATER (MISS).
                    player_shots(r, target_c_logic) = 1; % 1 means MISS
                    hit_miss_layer(r, c) = Sprites.MISS; % Show white dot
                    title('MISS!');
                end
                
                % Update the screen with the new hits/misses
                drawScene(my_scene, display_board, hit_miss_layer);
                pause(1);          % Wait 1 second
                player_turn = false; % End player turn
                
            else
                % CPU TURN
                title('Computer is firing...');
                pause(1);
                
                % Run the CPU logic function to pick a random shot.
                [cpu_shots, hit_miss_layer] = CPUTurn(cpu_shots, player_board_logic, hit_miss_layer, Sprites);
                
                % Update screen.
                drawScene(my_scene, display_board, hit_miss_layer);
                player_turn = true; % Pass turn back to player.
            end
            
            % VICTORY CHECK
            % Are all 5 CPU ships sunk?
            if all(cpu_ships_sunk)
                msgbox('CONGRATULATIONS! YOU DESTROYED THE ENEMY FLEET!', 'VICTORY');
                game_over = true; % Stop the loop.
            end
            
            % DEFEAT CHECK
            % Did the CPU hit us as many times as our total ship lengths?
            player_hits_taken = sum(sum(cpu_shots == 2));
            if player_hits_taken >= sum(Ships.lengths)
                 msgbox('YOUR FLEET HAS BEEN DESTROYED! GAME OVER.', 'DEFEAT');
                 game_over = true; % Stop the loop.
            end
            
        end
    end
end

% Functions

function ShowInstructions()
    % Displays a text box with the rules.
    msgbox({'HOW TO PLAY:', ...
            '', ...
            '1. Place your ships on the LEFT board.', ...
            '2. Click the RIGHT board to fire at the enemy.', ...
            '3. If you HIT a ship, you must solve a MATH PROBLEM to confirm the hit!', ...
            '4. If you get the math wrong, you MISS but can RETRY that spot next turn!', ...
            '5. Sink all enemy ships to win.', ...
            '', ...
            'Good Luck, Captain!'}, 'Instructions');
end

function [board_logic, display_board] = PlacePlayerShips(my_scene, display_board, board_logic, Ships, Sprites)
    % Loops through every ship in the fleet to let user place them.
    for s = 1:length(Ships.ids)
        current_id = Ships.ids(s);
        current_len = Ships.lengths(s);
        current_name = Ships.names{s};
        
        placed = false; % Flag to keep asking until valid placement.
        % Repeats the placement step if the user makes a mistake.
        % Only stops repeating once the ship is placed correctly.
        while ~placed
            % Tell user which ship they are placing.
            title(['Click to place start of ' current_name ' (' num2str(current_len) ' squares)']);
            
            % Get mouse click.
            [r, c] = getMouseInput(my_scene);
            
            % Validation: Must click on Left Board (1-10)
            if c > 10
                msgbox('Please click on the LEFT board (Columns 1-10).', 'Error');
                continue; % Restart loop
            end
            
            % Ask for Horizontal or Vertical
            %Creates screen to ask if horizontal vertical or cancel
            orient_choice = menu(['Orientation for ' current_name ' at (' num2str(r) ',' num2str(c) ')'], 'Horizontal', 'Vertical', 'Cancel');
            
            % If Cancel (3) or closed (0), restart loop
            if orient_choice == 3 || orient_choice == 0
                continue; 
            end
            
            % Convert choice to True/False (True if Horizontal).
            is_horiz = (orient_choice == 1);
            
            % VALIDATION START
            valid = true;
            r_end = r;
            c_end = c;
            
            % Calculate where the ship ends.
            if is_horiz
                c_end = c + current_len - 1;
                % If it sticks out past column 10, it's invalid.
                if c_end > 10, valid = false; end
            else
                r_end = r + current_len - 1;
                % If it sticks out past row 10, it's invalid.
                if r_end > 10, valid = false; end
            end
            
            % If it fits inside the board, check for overlap.
            if valid
                if is_horiz
                    % Check if any spot in this row is NOT 0 (meaning occupied).
                    if any(board_logic(r, c:c_end) ~= 0)
                        valid = false;
                    end
                else
                    % Check if any spot in this column is NOT 0.
                    if any(board_logic(r:r_end, c) ~= 0)
                        valid = false;
                    end
                end
            end
            
            if ~valid
                msgbox('Invalid placement! Ship goes out of bounds or overlaps.', 'Error');
            else
                %  PLACE SHIP
                % Updates the grid and draws the correct ship parts 
                % (head, body, tail) on the screen based on the chosen orientation fro.
                if is_horiz
                    % Update Logic: Mark these cells with the Ship ID.
                    % From the for loop using the current id finding the
                    % length of what the ship so the code creates the right ship
                    board_logic(r, c:c_end) = current_id;
                    % Update Visuals: Head, Body, Tail.
                    display_board(r, c) = Sprites.SHIP_LEFT;
                    display_board(r, c+1:c_end-1) = Sprites.SHIP_HORIZ;
                    display_board(r, c_end) = Sprites.SHIP_RIGHT;
                else
                    % Update Logic
                    board_logic(r:r_end, c) = current_id;
                    % Update Visuals: Head, Body, Tail.
                    display_board(r, c) = Sprites.SHIP_TOP;
                    display_board(r+1:r_end-1, c) = Sprites.SHIP_VERT;
                    display_board(r_end, c) = Sprites.SHIP_BOT;
                end
                
                % Redraw the board with the new ship.
                drawScene(my_scene, display_board);
                placed = true; % Exit the while loop for this ship.
            end
        end
    end
end

%a separate block of code for the Math Quiz
%output Returns 'is_correct' (True/False) so the main game knows if the shot hit
function [is_correct] = DoMathChallenge()
    % Pick two random numbers 1-12.
    num1 = randi([1, 12]);
    num2 = randi([1, 12]);
    % Pick an operation: 1=Add, 2=Subtract, 3=Multiply.
    op_type = randi(3); 
    
    % Switch case thing Checks the random operation number to determine which math logic to run,
    % effectively choosing between addition, subtraction, or multiplication for the current turn.
    switch op_type
        case 1 % Addition
            correct_ans = num1 + num2;
            q_str = sprintf('%d + %d = ?', num1, num2);
        case 2 % Subtraction
            % Swap numbers to make sure we don't get negative answers.
            if num1 < num2, temp=num1; num1=num2; num2=temp; end
            correct_ans = num1 - num2;
            q_str = sprintf('%d - %d = ?', num1, num2);
        case 3 % Multiplication
            % Make numbers smaller (1-9) for multiplication so it's not too hard.
            num1 = randi([1, 9]);
            num2 = randi([1, 9]);
            correct_ans = num1 * num2;
            q_str = sprintf('%d x %d = ?', num1, num2);
    end
    
    % Generate 2 fake answers (wrong ones).
    wrong_answers = [];
    while length(wrong_answers) < 2
        offset = randi([-5, 5]); % Create a number slightly bigger/smaller than real answer.
        val = correct_ans + offset;
        % Make sure fake answer isn't negative, isn't the real answer, and isn't a duplicate.
        if offset ~= 0 && val >= 0 && ~ismember(val, wrong_answers)
            wrong_answers = [wrong_answers, val];
        end
    end
    
    % Combine real answer with fake answers and shuffle them.
    options = [correct_ans, wrong_answers];
    options = options(randperm(length(options)));
    
    % Turn numbers into text for the menu button.
    option_strs = arrayfun(@num2str, options, 'UniformOutput', false);
    
    % Show the menu.
    user_choice_idx = menu(['HIT! Solve: ' q_str], option_strs{:});
    
    if user_choice_idx == 0
        user_ans = -999; % If they closed the menu, mark as wrong.
    else
        user_ans = options(user_choice_idx);
    end
    
    % Return true if they matched the correct answer.
    is_correct = (user_ans == correct_ans);
end

% Checks if every segment of the specific ship ID has been hit to determine if it is sunk.
function [is_sunk, ship_name] = CheckIfSunk(player_shots, cpu_board_logic, ship_id_hit, Ships)
    % Find all cells belonging to this specific ship ID.
    ship_mask = (cpu_board_logic == ship_id_hit);
    
    % Find all cells where player hit (2) AND it is this ship.
    shots_on_ship = (player_shots == 2) & ship_mask;
    
    % Count how many times we hit it. Does it equal the ship's length?
    is_sunk = sum(shots_on_ship(:)) == Ships.lengths(ship_id_hit);
    ship_name = Ships.names{ship_id_hit};
end

% Rapidly blinks the hit sprite on and off to visually signal that the enemy ship has been sunk.
function AnimateSinking(my_scene, display_board, hit_miss_layer, r, c, Sprites)
    % Quick loop to blink the tile 3 times.
    for blink = 1:3
        hit_miss_layer(r, c) = Sprites.BLANK; % Turn off sprite (Hide).
        drawScene(my_scene, display_board, hit_miss_layer);
        pause(0.1);
        hit_miss_layer(r, c) = Sprites.HIT;   % Turn on sprite (Show).
        drawScene(my_scene, display_board, hit_miss_layer);
        pause(0.1);
    end
end


function [cpu_shots, hit_miss_layer] = CPUTurn(cpu_shots, player_board_logic, hit_miss_layer, Sprites)
    % Keep picking random coordinates until we find one we haven't shot at yet
    valid_shot = false;
    while ~valid_shot
        cr = randi(10); % Random row 1-10
        cc = randi(10); % Random col 1-10
        if cpu_shots(cr, cc) == 0
            valid_shot = true;
        end
    end
    
    % Check if CPU hit the player (Is logic grid > 0?)
    % Checks if the chosen coordinate contains a ship (>0) to determine if the shot is a Hit or a Miss.
    if player_board_logic(cr, cc) > 0
        cpu_shots(cr, cc) = 2; % Mark Hit
        hit_miss_layer(cr, cc) = Sprites.HIT;
    else
        cpu_shots(cr, cc) = 1; % Mark Miss
        hit_miss_layer(cr, cc) = Sprites.MISS;
    end
end