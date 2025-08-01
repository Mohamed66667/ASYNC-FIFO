library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity async_fifo_tb is
end async_fifo_tb;

architecture behavior of async_fifo_tb is
  constant DATA_WIDTH : integer := 8;
  constant ADDR_WIDTH : integer := 4;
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

  -- Clock generation (moved up for better modularity)
  wr_clk <= not wr_clk after 10 ns;
  rd_clk <= not rd_clk after 15 ns;

  -- Instantiate FIFO
  UUT: async_fifo
    generic map (
      DATA_WIDTH => DATA_WIDTH,
      ADDR_WIDTH => ADDR_WIDTH
    )
    port map (
      wr_clk   => wr_clk,
      rd_clk   => rd_clk,
      wrst_n   => wrst_n,
      rrst_n   => rrst_n,
      wr_en    => wr_en,
      rd_en    => rd_en,
      wr_data  => wr_data,
      rd_data  => rd_data,
      full     => full,
      empty    => empty
    );

  -- Stimulus process
  pro: process
    variable expected_val : unsigned(DATA_WIDTH-1 downto 0);
  begin
    -- Reset both domains
    wrst_n <= '0';
    rrst_n <= '0';
    wait for 50 ns;
    wrst_n <= '1';
    rrst_n <= '1';

    -- === WRITE PHASE ===
    for i in 0 to 10 loop
      wait until rising_edge(wr_clk);
      if full = '0' then
        expected_val := to_unsigned(i * 3 + 2, DATA_WIDTH);  -- New pattern
        wr_data <= std_logic_vector(expected_val);
        wr_en <= '1';
      else
        wr_en <= '0';
      end if;
    end loop;
    wr_en <= '0';

    wait for 100 ns;

    -- === READ PHASE ===
    for i in 0 to 10 loop
      wait until rising_edge(rd_clk);
      if empty = '0' then
        rd_en <= '1';
        wait until rising_edge(rd_clk);
        rd_en <= '0';
        wait for 1 ns;
        expected_val := to_unsigned(i * 3 + 2, DATA_WIDTH);
        assert rd_data = std_logic_vector(expected_val)
          report "Data mismatch at index " & integer'image(i) &
                 ". Expected: " & integer'image(to_integer(expected_val)) &
                 ", Got: " & integer'image(to_integer(unsigned(rd_data)))
          severity error;
      else
        rd_en <= '0';
      end if;
    end loop;
    rd_en <= '0';

    wait for 100 ns;
    report "First test completed" severity note;

    -- === SINGLE WRITE/READ TEST ===
    wait until rising_edge(wr_clk);
    wait for 1 ns;
    if full = '0' then
        wr_data <= std_logic_vector(to_unsigned(88, DATA_WIDTH));
        wr_en <= '1';
        wait until rising_edge(wr_clk);
        wr_en <= '0';
    end if;

    wait for 100 ns;

    wait until rising_edge(rd_clk);
    wait for 1 ns;
    if empty = '0' then
        rd_en <= '1';
        wait until rising_edge(rd_clk);
        rd_en <= '0';
        wait for 1 ns;
        assert rd_data = std_logic_vector(to_unsigned(88, DATA_WIDTH))
          report "Final single read mismatch. Expected 88, got " &
                 integer'image(to_integer(unsigned(rd_data)))
          severity error;
    end if;

    wait for 100 ns;
    report "Testbench completed successfully" severity note;
    wait;
  end process;

end behavior;
