// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get myBudgets => 'My budgets';

  @override
  String get budgetButton => 'Budget';

  @override
  String get newBudget => 'New budget';

  @override
  String get name => 'Name';

  @override
  String get noBudget => 'No budget yet: add one.';

  @override
  String monthlyAmount(String amount) {
    return 'Monthly $amount';
  }

  @override
  String runningAmount(String amount) {
    return 'Running $amount';
  }

  @override
  String get rename => 'Rename';

  @override
  String get personalBudget => 'My personal budget';

  @override
  String get sourceActual => 'actual';

  @override
  String get sourceForecast => 'forecast';

  @override
  String get sourcePlan => 'plan';

  @override
  String linesHeading(String source) {
    return 'Lines ($source)';
  }

  @override
  String get line => 'Line';

  @override
  String get due => 'Due';

  @override
  String get smoothed => 'Smoothed';

  @override
  String get actual => 'Actual';

  @override
  String get forecast => 'Forecast';

  @override
  String get totals => 'Totals';

  @override
  String get incomes => 'Incomes';

  @override
  String get costs => 'Costs';

  @override
  String get balance => 'Balance';

  @override
  String get runningAtEnd => 'Running balance at the end of the month';

  @override
  String get transactions => 'Transactions';

  @override
  String get transactionButton => 'Transaction';

  @override
  String get pots => 'Pots';

  @override
  String get addPot => 'Add a pot';

  @override
  String goal(String amount) {
    return 'goal $amount';
  }

  @override
  String goalBy(String amount, String date) {
    return 'goal $amount by $date';
  }

  @override
  String until(String date) {
    return 'until $date';
  }

  @override
  String get addLine => 'Add a line';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get yes => 'Yes';

  @override
  String get category => 'Category';

  @override
  String get amount => 'Amount';

  @override
  String get income => 'Income';

  @override
  String get note => 'Note';

  @override
  String get date => 'Date';

  @override
  String get firstDue => 'First due';

  @override
  String get from => 'From';

  @override
  String get lastDay => 'Last day';

  @override
  String get by => 'By';

  @override
  String get newLine => 'New line';

  @override
  String get newTransaction => 'New transaction';

  @override
  String get changeTransaction => 'Change the transaction';

  @override
  String get newPot => 'New pot';

  @override
  String get feedsNoPot => 'Feeds no pot';

  @override
  String feedsPot(String pot) {
    return 'Feeds $pot';
  }

  @override
  String get unplanned => 'Unplanned';

  @override
  String get noPot => 'No pot';

  @override
  String intoPot(String pot) {
    return 'Into $pot';
  }

  @override
  String paidFromPot(String pot) {
    return 'Paid from $pot';
  }

  @override
  String get goalOptional => 'Goal (optional)';

  @override
  String get byADate => 'By a date';

  @override
  String get endIt => 'End it…';

  @override
  String get removeIt => 'Remove it';

  @override
  String endLine(String name) {
    return 'End $name';
  }

  @override
  String get goesOn => 'Goes on';

  @override
  String removeQuestion(String name) {
    return 'Remove $name?';
  }

  @override
  String get removeTransactionQuestion => 'Remove this transaction?';

  @override
  String get repeatMonthly => 'monthly';

  @override
  String get repeatQuarterly => 'quarterly';

  @override
  String get repeatYearly => 'yearly';

  @override
  String get repeatWeekly => 'weekly';

  @override
  String get repeatOnce => 'once';

  @override
  String get settings => 'Settings';

  @override
  String get yourName => 'Your name';

  @override
  String get noNameSet => 'How the other members see you';

  @override
  String get server => 'Server';

  @override
  String get noServer =>
      'Not on a server: your budgets sync only with your devices nearby, on the same network, and have no encrypted backup.';

  @override
  String onServer(String username, String server) {
    return '$username on $server';
  }

  @override
  String get joinServer => 'Join a server';

  @override
  String get address => 'Address';

  @override
  String get invitationToken => 'Invitation from the operator';

  @override
  String get username => 'Username';

  @override
  String synced(String sent, String received) {
    return 'Sent $sent, received $received';
  }

  @override
  String get recovery => 'Recovery';

  @override
  String get recoveryOn =>
      'A backup on the server is locked by your recovery phrase.';

  @override
  String get recoveryOff =>
      'No recovery phrase yet: if you lose all your devices, your budgets are lost.';

  @override
  String get setUpRecovery => 'Set up recovery';

  @override
  String get ownPhrase => 'Your own phrase (optional)';

  @override
  String get writePhrase =>
      'Write this phrase down and keep it safe: nobody, the server\'s operator included, can give it back.';

  @override
  String get recover => 'Recover after losing your devices';

  @override
  String get phrase => 'Recovery phrase';

  @override
  String get devices => 'Devices';

  @override
  String get showCode => 'Link another device';

  @override
  String get codeWarning =>
      'On the new device, choose “Make this device one of mine” and enter this code. Keep it secret: it opens all your budgets.';

  @override
  String get linkThis => 'Make this device one of mine';

  @override
  String get code => 'Code';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get close => 'Close';

  @override
  String get acceptInvitation => 'Join a budget with an invitation';

  @override
  String get invitation => 'Invitation';

  @override
  String get usernameIfNew => 'Username, if new on this server';

  @override
  String get askedToJoin =>
      'Asked to join: an Admin\'s device lets you in at its next sync. Then sync again.';

  @override
  String get members => 'Members';

  @override
  String get noName => '(no name yet)';

  @override
  String get you => 'you';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get roleEditor => 'Editor';

  @override
  String get roleReader => 'Reader';

  @override
  String get invite => 'Invite';

  @override
  String get validDays => 'Valid for (days)';

  @override
  String get giveInvitation =>
      'Give this invitation, valid once. Then sync now and then: your device lets them in.';

  @override
  String get changeRole => 'Change the role';

  @override
  String get removeMember => 'Remove from the budget';

  @override
  String removeMemberQuestion(String name) {
    return 'Remove $name? They keep what they had, and get nothing new.';
  }

  @override
  String get leave => 'Leave the budget';

  @override
  String get leaveQuestion => 'Leave this budget?';

  @override
  String get fromOther => 'from another budget';

  @override
  String toBudget(String budget) {
    return 'Goes to the $budget budget';
  }

  @override
  String removeThereToo(String budget) {
    return 'Remove this transaction? It is removed from $budget too.';
  }

  @override
  String get amounts => 'Amounts over time';

  @override
  String get start => 'Start';

  @override
  String changeNumber(int number) {
    return 'Change $number';
  }

  @override
  String get repeats => 'Repeats';

  @override
  String get addChange => 'Add a change';

  @override
  String get changeAmount => 'Change this amount';

  @override
  String get asBefore => 'As before';

  @override
  String get removeAmount => 'Remove this change';

  @override
  String get removeAmountQuestion =>
      'Remove this change? The amount before goes on.';

  @override
  String heldIn(String budget) {
    return 'This line belongs to the $budget budget: changes are made there.';
  }

  @override
  String get whereItGoes => 'Where its money goes';

  @override
  String get redirect => 'Send it elsewhere from a date…';

  @override
  String get export => 'Export';

  @override
  String exportedTo(String folder) {
    return 'Saved in $folder';
  }

  @override
  String get removed => 'Removed';

  @override
  String get undo => 'Undo';

  @override
  String get trash => 'Trash';

  @override
  String get trashEmpty => 'Nothing deleted in the last 30 days.';

  @override
  String get restore => 'Restore';

  @override
  String get restored => 'Restored';

  @override
  String deletedOn(String date) {
    return 'Deleted on $date';
  }

  @override
  String get emptyTrash => 'Empty the trash';

  @override
  String get emptyTrashQuestion =>
      'Empty the trash? What is in it can\'t be restored afterwards.';

  @override
  String get planned => 'Planned';

  @override
  String get noCategory => '(no category)';

  @override
  String yearByCategory(int year) {
    return '$year by category';
  }

  @override
  String get yearForecastHint =>
      'Planned: the whole year\'s plan. Actual: what happened so far. Forecast: the actual of the past months and the plan of the coming ones, the expected total at the end of the year. Costs are negative; money paid from a pot isn\'t counted, its allocations are.';

  @override
  String get byCategory => 'Year by category';

  @override
  String addedBy(String who, String when) {
    return 'Added: $who, $when';
  }

  @override
  String changedBy(String who, String when) {
    return 'Last changed: $who, $when';
  }

  @override
  String get notifications => 'Notifications';

  @override
  String get noNotifications => 'Nothing new.';

  @override
  String get aBudget => 'a budget';

  @override
  String noticeAmount(
    String who,
    String subject,
    String budget,
    String before,
    String after,
  ) {
    return '$who changed $subject in $budget: $before → $after';
  }

  @override
  String noticeJoined(String who, String budget) {
    return '$who joined $budget';
  }

  @override
  String noticeLeft(String who, String budget) {
    return '$who left $budget';
  }

  @override
  String noticeRole(String budget, String role) {
    return 'Your role in $budget is now $role';
  }

  @override
  String noticeRemoved(String budget) {
    return 'You are no longer a member of $budget';
  }

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Bring back from the archive';

  @override
  String get deleteBudget => 'Delete for good';

  @override
  String deleteBudgetQuestion(String name) {
    return 'Delete $name for good, for every member? It can\'t be undone.';
  }

  @override
  String get archivedReadOnly => 'Archived: read only for everyone.';

  @override
  String noticeArchived(String who, String budget) {
    return '$who archived $budget';
  }

  @override
  String noticeUnarchived(String who, String budget) {
    return '$who brought $budget back from the archive';
  }

  @override
  String noticeDeleted(String who, String budget) {
    return '$who deleted $budget for good';
  }

  @override
  String get paidBy => 'Paid by';

  @override
  String get paidTo => 'Paid to';

  @override
  String get budgetMoney => 'The budget\'s money';

  @override
  String get noOne => 'No one';

  @override
  String paidByName(String name) {
    return 'paid by $name';
  }

  @override
  String paidToName(String name) {
    return 'paid to $name';
  }

  @override
  String get errWrongCurrency => 'the amount isn\'t in the budget\'s currency';

  @override
  String get errNoLine => 'no such line';

  @override
  String get errNoPot => 'no such pot';

  @override
  String get errKindMismatch =>
      'an income can\'t realise a cost line, nor the reverse';

  @override
  String get errPotNeedsCost => 'only costs move money into or out of a pot';

  @override
  String get errPotMismatch =>
      'a transaction on an allocation line goes into that line\'s pot';

  @override
  String get errNoTransaction => 'no such transaction';

  @override
  String get errLineInUse =>
      'the line has transactions: remove them first, or end the line';

  @override
  String get errBeforeStart =>
      'the line would end before it starts: remove it instead';

  @override
  String get errNotPositive => 'a line\'s amount must be positive';

  @override
  String get errNoRevision => 'no change of the line on that date';

  @override
  String get errOnlyRevision =>
      'a line keeps at least one amount: remove the line instead';

  @override
  String get errEnded => 'the line has ended by that date';

  @override
  String get errLineGone =>
      'its line is in the trash too: restore the line first';

  @override
  String get errRealisedFrom =>
      'the line has transactions from that date: remove them first, or choose a later date';

  @override
  String get errPayeeNeedsCost => 'only a cost can be paid to a member';

  @override
  String get errBadSettlement =>
      'a payment between members goes from one member to another, on no line and no pot';

  @override
  String get errWrongPhrase => 'wrong recovery phrase';

  @override
  String get errNotMember => 'not a member of this budget';

  @override
  String get errDeleted => 'this budget is deleted';

  @override
  String get errAdminOnly => 'only an Admin may do this';

  @override
  String get errLastAdmin =>
      'a budget keeps at least one Admin: promote someone else first';

  @override
  String get errArchiveFirst => 'archive the budget before deleting it';

  @override
  String get errEditorsOnly => 'only an Admin or an Editor changes a budget';

  @override
  String get errArchived => 'this budget is archived: it is read only';

  @override
  String get errHasData => 'this device already has data: link a new one';

  @override
  String get errNotInTrash => 'it\'s no longer in the trash';

  @override
  String get errNoServer => 'no server yet: join one first';

  @override
  String get errNotOwnDevice => 'not a device of this member';

  @override
  String get errNotInvitation => 'not an invitation';

  @override
  String get errCostOnlyGoes =>
      'only a cost\'s money goes into a pot or another budget';

  @override
  String get errCostWithoutPot =>
      'only a cost, without a pot, goes to another budget';

  @override
  String get errOtherCurrency => 'the other budget has another currency';

  @override
  String get errBadProof => 'the proof of membership is wrong';

  @override
  String get errWeakPhrase => 'too weak: at least 4 words and 20 letters';

  @override
  String get errBudgetGone => 'this budget is gone';

  @override
  String get errChooseUsername => 'new on this server: choose a username';

  @override
  String get errNoItem => 'no such line or transaction';

  @override
  String get errNotDeviceCode => 'not a device code';

  @override
  String get errNotToken => 'not an invitation token';

  @override
  String errRefused(String reason) {
    return 'refused: $reason';
  }

  @override
  String get scan => 'Scan a QR code';
}
