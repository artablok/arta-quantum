package main

import (
	"fmt"
	"os"

	"github.com/artablok/arta-quantum/app"
	"github.com/artablok/arta-quantum/cmd/artad/cmd"

	svrcmd "github.com/cosmos/cosmos-sdk/server/cmd"
)

func main() {
	rootCmd := cmd.NewRootCmd()
	if err := svrcmd.Execute(rootCmd, "ARTAD", app.DefaultNodeHome); err != nil {
		fmt.Fprintln(rootCmd.OutOrStderr(), err)
		os.Exit(1)
	}
}
