library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_pwm_generator is
-- Testbench không có port giao ti?p ra ngoài
end tb_pwm_generator;

architecture Behavioral of tb_pwm_generator is
    signal clk : std_logic := '0';
    signal duty : std_logic_vector(7 downto 0) := (others => '0');
    signal pwm_out : std_logic;

    constant clk_period : time := 10 ns; -- 10ns týõng ?ng 100MHz
begin
    -- G?i th?ng kh?i PWM ð? test (không g?i file Wrapper c?a Block Design)
    uut: entity work.pwm_generator
        port map (
            clk => clk,
            duty => duty,
            pwm_out => pwm_out
        );

    -- T?o xung clock liên t?c
    clk_process: process
    begin
        clk <= '0';
        wait for clk_period/2;
        clk <= '1';
        wait for clk_period/2;
    end process;

    -- K?ch b?n mô ph?ng
    stim_proc: process
    begin
        duty <= std_logic_vector(to_unsigned(0, 8));
        wait for 2 ms; 

        duty <= std_logic_vector(to_unsigned(25, 8));
        wait for 2 ms;

        duty <= std_logic_vector(to_unsigned(75, 8));
        wait for 2 ms;

        duty <= std_logic_vector(to_unsigned(100, 8));
        wait for 2 ms;

        wait; 
    end process;
end Behavioral;