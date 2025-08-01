library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity async_fifo_tb is
end async_fifo_tb;

architecture behavior of async_fifo_tb is
  constant DATA_WIDTH : integer := 8;
  constant ADDR_WIDTH : integer := 4;
  constant DEPTH : integer := 15;
  signal wr_clk, rd_clk, wrst_n, rrst_n, wr_en, rd_en : std_logic := '0';

  signal wr_data        : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0');
  signal rd_data        : std_logic_vector(DATA_WIDTH-1 downto 0);
  signal full, empty    : std_logic;

  component async_fifo
    generic (
      DATA_WIDTH : integer := 8;
      ADDR_WIDTH : integer := 8;
      DEPTH : integer := 15
    );
    port (
      wr_clk, rd_clk, wrst_n, rrst_n, wr_en, rd_en  : in  std_logic;
      wr_data    : in  std_logic_vector(DATA_WIDTH-1 downto 0);
      rd_data    : out std_logic_vector(DATA_WIDTH-1 downto 0);
      full, empty       : out std_logic
    );
  end component;

begin
  -- Instantiate FIFO
  UUT: async_fifo
    generic map (
      DATA_WIDTH => DATA_WIDTH, ADDR_WIDTH => ADDR_WIDTH
    )
    port map (
      wr_clk   => wr_clk, rd_clk   => rd_clk, wrst_n   => wrst_n, rrst_n   => rrst_n,
      wr_en    => wr_en, rd_en    => rd_en, wr_data  => wr_data, rd_data  => rd_data,
      full     => full, empty    => empty
    );

  -- Clock generation
  wr_clk <= not wr_clk after 10 ns;
  rd_clk <= not rd_clk after 15 ns;

  -- Stimulus process
  pro: process
  begin
    -- Reset
    wrst_n <= '0';
    rrst_n <= '0';
    wait for 50 ns;
    wrst_n <= '1';
    rrst_n <= '1';

    -- Write new pattern: multiples of 3 starting from 3 (i.e., 3,6,9,...)
    for i in 0 to 10 loop
      wait until rising_edge(wr_clk);
      if full = '0' then
        wr_data <= std_logic_vector(to_unsigned(i * 3, DATA_WIDTH));
        wr_en <= '1';
      else
        wr_en <= '0';
      end if;
    end loop;
    wr_en <= '0';

    wait for 100 ns;

    for i in 0 to 10 loop
      wait until rising_edge(rd_clk);
      if empty = '0' then
        rd_en <= '1';
      else
        rd_en <= '0';
      end if;
    end loop;
    rd_en <= '0';

    wait for 100 ns;
    report "Test completed" severity note;

    -- Write new value (e.g., 99)
    wait until rising_edge(wr_clk);
    wait for 1 ns;
    if full = '0' then
        wr_data <= std_logic_vector(to_unsigned(99, DATA_WIDTH));
        wr_en <= '1';
        wait until rising_edge(wr_clk);
        wr_en <= '0';
    end if;

    wait for 100 ns;

    -- Read and assert 99
    wait until rising_edge(rd_clk);
    wait for 1 ns;
    if empty = '0' then
        rd_en <= '1';
        wait until rising_edge(rd_clk);
        rd_en <= '0';
        wait for 1 ns;
        assert rd_data = std_logic_vector(to_unsigned(99, DATA_WIDTH)) report "Data mismatch" severity error;
    end if;
    wait for 100 ns;
    report "Test completed" severity note;
    report "Testbench completed successfully" severity note;
    wait;
  end process;
end behavior;
