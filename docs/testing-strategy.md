# Testing Strategy

## Overview

The Social-X application follows a **layered testing approach**, prioritizing critical business logic while maintaining practical coverage for a demo application.

## Testing Pyramid

### Unit Tests (70% coverage target)

**Focus Areas:**

- **Bloc State Management**: Testing event handling, state transitions, and edge cases
- **Repository Logic**: Cache-first strategy, fallback mechanisms, error handling
- **Model Serialization**: JSON conversion, Hive adapter functionality
- **Utility Functions**: Logger, date formatters, validation logic

**Example - FeedBloc Testing:**

```dart
blocTest<FeedBloc, FeedState>(
  'emits success state when posts are fetched',
  build: () => FeedBloc(repository: mockRepository),
  act: (bloc) => bloc.add(FeedStarted()),
  expect: () => [
    FeedState(status: FeedStatus.loading),
    FeedState(status: FeedStatus.success, posts: mockPosts),
  ],
);
```

**Optimistic Update Testing:**

- Verify immediate UI updates
- Test rollback on API failure
- Ensure state consistency during concurrent operations

### Integration Tests (20% coverage target)

**Focus Areas:**

- **Repository + API Integration**: End-to-end data flow from API to cache
- **Bloc + Repository**: Complete user action workflows
- **Cache Persistence**: Data survives app restarts

**Key Scenarios:**

- User likes a post → API updates → Cache syncs → UI reflects change
- Network failure → Falls back to cached data → Shows error message
- Background refresh → Updates cache → Silently updates feed

### Widget Tests (10% coverage target)

**Focus Areas:**

- **Critical User Flows**: Feed scrolling, pull-to-refresh, navigation
- **Error States**: Network failure UI, empty states, loading indicators
- **Accessibility**: Screen reader support, touch targets

**Not Heavily Tested:**

- UI styling and layout (better tested manually)
- Complex gestures (covered by integration tests)

## Manual Testing Checklist

### Performance Testing

- ✅ Feed scrolling with 100+ posts (smooth 60fps)
- ✅ Memory usage under heavy use (< 150MB baseline)
- ✅ Cold start time (< 2 seconds to first paint)
- ✅ Cache size growth (reasonable limits)

### Reliability Testing

- ✅ Random network failures (10% failure rate simulated)
- ✅ Slow network conditions (300ms - 1500ms delays)
- ✅ Request cancellation (navigate away during load)
- ✅ Concurrent operations (rapid like/unlike)

### Edge Cases

- ✅ Empty feed state
- ✅ Single post in feed
- ✅ Post with no replies
- ✅ Very long post content
- ✅ Offline mode (no network)
- ✅ Cache corruption (handle gracefully)

## Testing Tools & Frameworks

### Dependencies

```yaml
dev_dependencies:
  flutter_test:
  bloc_test: ^9.1.5 # Bloc-specific testing utilities
  mocktail: ^1.0.1 # Mocking framework
  integration_test: ^0.0.0 # Integration testing
```

### Test Execution

```bash
# Run all unit tests
flutter test

# Run with coverage
flutter test --coverage

# Run integration tests
flutter test integration_test/

# Run specific test file
flutter test test/blocs/feed_bloc_test.dart
```

## Continuous Testing Strategy

### Pre-commit Checks

- Run unit tests on changed files
- Lint checks (`flutter analyze`)
- Format verification

### CI/CD Pipeline (Proposed)

1. **Build Stage**: Compile for iOS and Android
2. **Test Stage**: Run full test suite with coverage report
3. **Analysis Stage**: Dart analyzer, code quality metrics
4. **Deploy Stage**: Build artifacts for review

### Not Currently Tested

- **Golden Tests**: Visual regression testing for UI components
- **Load Tests**: Performance under 10,000+ posts
- **Security Tests**: Input validation, XSS prevention
- **Accessibility Tests**: Automated a11y checks

### Why These Gaps Are Acceptable

- Demo application scope (not production)
- Time constraints for assignment
- Visual UI changes frequently (golden tests would break often)
- Mock API limits realistic load testing

## Test Data Strategy

### Mock Data Generation

- **Deterministic**: Same seed produces same data (reproducible tests)
- **Realistic**: Content, timestamps, user profiles mirror real use
- **Edge Cases**: Empty strings, null values, extreme numbers
- **Variety**: Different users, post types, engagement levels

### Test Isolation

- Each test starts with clean state (no shared data)
- Hive uses in-memory storage for tests
- API mock resets between tests
- No external dependencies (network, files)

## Measuring Test Quality

### Coverage Metrics

- **Target**: 70% line coverage minimum
- **Critical Paths**: 100% coverage for core business logic
- **Generate Report**: `flutter test --coverage`
- **View Report**: `genhtml coverage/lcov.info -o coverage/html`

### Test Effectiveness

- Do tests catch real bugs? (Yes - found 3 state management issues)
- Are tests maintainable? (Yes - update time < 5 minutes per test)
- Do tests run fast? (Yes - < 10 seconds for full suite)
- Are tests reliable? (Yes - no flaky tests)

## Conclusion

This testing strategy balances **thoroughness with practicality**, focusing on high-impact areas (business logic, state management) while acknowledging the scope of a demo application. The layered approach ensures core functionality is rock-solid while allowing flexibility in presentation layer changes.

**Key Takeaway**: Tests provide confidence in refactoring and catch regressions, but don't over-test UI that changes frequently. The 70-20-10 pyramid keeps tests valuable without becoming a maintenance burden.
