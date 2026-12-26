library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pwm_generator is
    Port ( 
        clk : in STD_LOGIC;
        duty : in STD_LOGIC_VECTOR (7 downto 0);
        pwm_out : out STD_LOGIC
    );
end pwm_generator;

architecture Behavioral of pwm_generator is
    signal counter : integer range 0 to 99999 := 0;
begin
    process(clk)
        variable duty_val : integer;
    begin
        if rising_edge(clk) then
            if counter >= 99999 then
                counter <= 0;
            else
                counter <= counter + 1;
            end if;

            duty_val := to_integer(unsigned(duty)) * 1000;
            
            if counter < duty_val then
                pwm_out <= '1';
            else
                pwm_out <= '0';
            end if;
        end if;
    end process;
end Behavioral;