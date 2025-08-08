# This file contains the configuration for Credo.
# If you find anything wrong or unclear, please report an
# issue on GitHub: https://github.com/rrrene/credo/issues

%{
  configs: [
    %{
      name: "default",
      files: %{
        # Directories and file patterns Credo will analyze:
        included: [
          "lib/",
          "src/",
          "test/",
          "web/",
          "apps/*/lib/",
          "apps/*/src/",
          "apps/*/test/",
          "apps/*/web/"
        ],
        # Paths to exclude (e.g., build artifacts, deps, node_modules):
        excluded: [~r"/_build/", ~r"/deps/", ~r"/node_modules/"]
      },
      plugins: [],
      requires: [],
      # Enable more strict checks
      strict: true,
      # Parsing timeout in ms
      parse_timeout: 5000,
      # Colored output
      color: true,
      checks: %{
        enabled: [
          #
          ## Consistency Checks
          #
          # Ensures consistent naming for exception modules
          {Credo.Check.Consistency.ExceptionNames, []},
          # Warns if files mix Windows/Unix line endings
          {Credo.Check.Consistency.LineEndings, []},
          # Ensures consistent style for pattern matching in params
          {Credo.Check.Consistency.ParameterPatternMatching, []},
          # Checks consistent spacing around operators (e.g., +, -, etc.)
          {Credo.Check.Consistency.SpaceAroundOperators, []},
          # Ensures consistent spacing inside parentheses
          {Credo.Check.Consistency.SpaceInParentheses, []},
          # Warns if indentation uses both tabs & spaces
          {Credo.Check.Consistency.TabsOrSpaces, []},

          #
          ## Design Checks
          #
          # Priority values: :low, :normal, :high, :higher
          {Credo.Check.Design.AliasUsage,
           [priority: :low, if_nested_deeper_than: 2, if_called_more_often_than: 0]},
          # Suggests aliasing modules used frequently or nested deeply
          # Warns about FIXME tags in code
          {Credo.Check.Design.TagFIXME, []},
          # Warns about TODO tags; exit_status=2 fails Credo on TODO
          {Credo.Check.Design.TagTODO, [exit_status: 2]},

          #
          ## Readability Checks
          #
          # Enforces alphabetical order of aliases
          {Credo.Check.Readability.AliasOrder, []},
          # Checks naming conventions for functions
          {Credo.Check.Readability.FunctionNames, []},
          # Suggests underscores for large numeric literals (e.g., 1_000_000)
          {Credo.Check.Readability.LargeNumbers, []},
          {Credo.Check.Readability.MaxLineLength, [priority: :low, max_length: 120]},
          # Warns about lines exceeding 120 chars
          # Checks naming conventions for module attributes
          {Credo.Check.Readability.ModuleAttributeNames, []},
          # Encourages adding module-level documentation
          {Credo.Check.Readability.ModuleDoc, []},
          # Ensures module names follow Elixir conventions (PascalCase)
          {Credo.Check.Readability.ModuleNames, []},
          # Warns if parentheses are missing in conditions
          {Credo.Check.Readability.ParenthesesInCondition, []},
          # Suggests removing parentheses for 0-arity defs
          {Credo.Check.Readability.ParenthesesOnZeroArityDefs, []},
          # Warns about piping into an anonymous function
          {Credo.Check.Readability.PipeIntoAnonymousFunctions, []},
          # Encourages `?` suffix for boolean/predicate functions
          {Credo.Check.Readability.PredicateFunctionNames, []},
          # Suggests using `try do` block implicitly
          {Credo.Check.Readability.PreferImplicitTry, []},
          # Warns about multiple consecutive blank lines
          {Credo.Check.Readability.RedundantBlankLines, []},
          # Warns about semicolon usage
          {Credo.Check.Readability.Semicolons, []},
          # Ensures a space after commas
          {Credo.Check.Readability.SpaceAfterCommas, []},
          # Encourages consistent usage of string sigils (~s)
          {Credo.Check.Readability.StringSigils, []},
          # Warns if file doesn't end with a blank line
          {Credo.Check.Readability.TrailingBlankLine, []},
          # Warns about trailing whitespace
          {Credo.Check.Readability.TrailingWhiteSpace, []},
          # Warns if alias expansions are redundant
          {Credo.Check.Readability.UnnecessaryAliasExpansion, []},
          # Checks variable names for clarity, snake_case
          {Credo.Check.Readability.VariableNames, []},
          # Warns if a `with` has only one clause
          {Credo.Check.Readability.WithSingleClause, []},

          #
          ## Refactoring Opportunities
          #
          # Suggests rewriting calls to `apply/2,3`
          {Credo.Check.Refactor.Apply, []},
          # Warns about complex usage of `cond`
          {Credo.Check.Refactor.CondStatements, []},
          # Warns if function has too many decision points
          {Credo.Check.Refactor.CyclomaticComplexity, []},
          # Suggests combining `Enum.filter + Enum.count` => `Enum.count/2`
          {Credo.Check.Refactor.FilterCount, []},
          # Suggests merging consecutive filters
          {Credo.Check.Refactor.FilterFilter, []},
          # Warns if a function has too many params
          {Credo.Check.Refactor.FunctionArity, []},
          # Warns if quote blocks are too large
          {Credo.Check.Refactor.LongQuoteBlocks, []},
          # Suggests using `Enum.map_join` instead of `map |> join`
          {Credo.Check.Refactor.MapJoin, []},
          # Warns if a match is used directly in a condition
          {Credo.Check.Refactor.MatchInCondition, []},
          # Warns about `unless !condition`
          {Credo.Check.Refactor.NegatedConditionsInUnless, []},
          # Warns about negated condition in an if/else
          {Credo.Check.Refactor.NegatedConditionsWithElse, []},
          # Warns if code has excessive nesting
          {Credo.Check.Refactor.Nesting, []},
          # Warns if a `with` has redundant result usage
          {Credo.Check.Refactor.RedundantWithClauseResult, []},
          # Suggests merging consecutive rejects
          {Credo.Check.Refactor.RejectReject, []},
          # Warns about using `unless` with `else`
          {Credo.Check.Refactor.UnlessWithElse, []},
          # Warns about certain complexities in `with` clauses
          {Credo.Check.Refactor.WithClauses, []},

          #
          ## Warnings
          #
          # Warns about storing config in a module attribute
          {Credo.Check.Warning.ApplicationConfigInModuleAttribute, []},
          # Warns about boolean ops on the same values (x && x)
          {Credo.Check.Warning.BoolOperationOnSameValues, []},
          # Warns if `dbg()` calls are left in code
          {Credo.Check.Warning.Dbg, []},
          # Suggests more efficient ways to check emptiness
          {Credo.Check.Warning.ExpensiveEmptyEnumCheck, []},
          # Warns if `IEx.pry` calls remain
          {Credo.Check.Warning.IExPry, []},
          # Warns if `IO.inspect` calls remain
          {Credo.Check.Warning.IoInspect, []},
          # Warns if logger config misses :metadata
          {Credo.Check.Warning.MissedMetadataKeyInLoggerConfig, []},
          # Warns about x - x, x / x, etc.
          {Credo.Check.Warning.OperationOnSameValues, []},
          # Warns about ops that always yield the same result
          {Credo.Check.Warning.OperationWithConstantResult, []},
          # Warns if `raise` is used inside `rescue` incorrectly
          {Credo.Check.Warning.RaiseInsideRescue, []},
          # Warns if type specs incorrectly reference structs
          {Credo.Check.Warning.SpecWithStruct, []},
          # Warns about using `System.cmd` or similar unsafely
          {Credo.Check.Warning.UnsafeExec, []},
          # Warns if Enum.* is called but result is unused
          {Credo.Check.Warning.UnusedEnumOperation, []},
          # Same for File.* calls
          {Credo.Check.Warning.UnusedFileOperation, []},
          # Same for Keyword.* calls
          {Credo.Check.Warning.UnusedKeywordOperation, []},
          # Same for List.* calls
          {Credo.Check.Warning.UnusedListOperation, []},
          # Same for Path.* calls
          {Credo.Check.Warning.UnusedPathOperation, []},
          # Same for Regex.* calls
          {Credo.Check.Warning.UnusedRegexOperation, []},
          # Same for String.* calls
          {Credo.Check.Warning.UnusedStringOperation, []},
          # Same for Tuple.* calls
          {Credo.Check.Warning.UnusedTupleOperation, []},
          # Warns if test files don't end with `_test.exs`
          {Credo.Check.Warning.WrongTestFileExtension, []}
        ],
        disabled: [
          #
          # Checks scheduled for next check update (opt-in for now)
          # Future check for truncating UtcNow?
          {Credo.Check.Refactor.UtcNowTruncate, []},

          #
          # Controversial/experimental checks (opt-in by moving them to `:enabled`)
          #
          # Ensures consistent multi-alias/import usage
          {Credo.Check.Consistency.MultiAliasImportRequireUse, []},
          # Warns about variable naming consistency
          {Credo.Check.Consistency.UnusedVariableNames, []},
          # Warns if code is duplicated
          {Credo.Check.Design.DuplicatedCode, []},
          # Warns if test is skipped without a comment
          {Credo.Check.Design.SkipTestWithoutComment, []},
          # Warns if alias uses `as:` unnecessarily
          {Credo.Check.Readability.AliasAs, []},
          # Suggests using multi-line pipes more clearly
          {Credo.Check.Readability.BlockPipe, []},
          # Warns about `@impl true` usage issues
          {Credo.Check.Readability.ImplTrue, []},
          # Checks usage of multi-alias statements
          {Credo.Check.Readability.MultiAlias, []},
          # Warns about nested function calls
          {Credo.Check.Readability.NestedFunctionCalls, []},
          # Suggests avoiding single-arity pipe usage
          {Credo.Check.Readability.OneArityFunctionInPipe, []},
          # Encourages one pipe operator per line
          {Credo.Check.Readability.OnePipePerLine, []},
          # Suggests separate alias/require statements
          {Credo.Check.Readability.SeparateAliasRequire, []},
          # Suggests not piping a single function block
          {Credo.Check.Readability.SingleFunctionToBlockPipe, []},
          # Warns about using a single pipe
          {Credo.Check.Readability.SinglePipe, []},
          # Enforces specs for public functions
          {Credo.Check.Readability.Specs, []},
          # Strict ordering of module attributes, imports, etc.
          {Credo.Check.Readability.StrictModuleLayout, []},
          # Warns about custom tuple usage in with statements
          {Credo.Check.Readability.WithCustomTaggedTuple, []},
          # Warns about high ABC (assignments, branches, conditions)
          {Credo.Check.Refactor.ABCSize, []},
          # Suggests avoiding Enum.concat/append for single items
          {Credo.Check.Refactor.AppendSingleItem, []},
          # Warns about !! condition
          {Credo.Check.Refactor.DoubleBooleanNegation, []},
          # Suggests combining consecutive filter/reject
          {Credo.Check.Refactor.FilterReject, []},
          # Warns if leftover `IO.puts` calls remain
          {Credo.Check.Refactor.IoPuts, []},
          # Suggests combining consecutive map calls
          {Credo.Check.Refactor.MapMap, []},
          # Analyzes module dependencies for complexity
          {Credo.Check.Refactor.ModuleDependencies, []},
          # Warns about using `!is_nil(x)` vs `x != nil`
          {Credo.Check.Refactor.NegatedIsNil, []},
          # Warns about `async: true` usage
          {Credo.Check.Refactor.PassAsyncInTestCases, []},
          # Suggests not starting a pipe chain with a value
          {Credo.Check.Refactor.PipeChainStart, []},
          # Suggests merging consecutive reject/filter
          {Credo.Check.Refactor.RejectFilter, []},
          # Warns about variable rebinding
          {Credo.Check.Refactor.VariableRebinding, []},
          # Warns about lazy logging usage
          {Credo.Check.Warning.LazyLogging, []},
          # Warns about potential environment leaks
          {Credo.Check.Warning.LeakyEnvironment, []},
          # Warns if `Map.get` usage is unsafe
          {Credo.Check.Warning.MapGetUnsafePass, []},
          # Warns if `Mix.env()` is used improperly
          {Credo.Check.Warning.MixEnv, []},
          # Warns about `String.to_atom` usage
          {Credo.Check.Warning.UnsafeToAtom, []}
          # {Credo.Check.Refactor.MapInto, []}, # Example of another optional check

          #
          # Custom checks can be created using `mix credo.gen.check`.
          #
        ]
      }
    }
  ]
}
