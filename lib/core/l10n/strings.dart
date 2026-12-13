import 'package:masroofy/data/models/enums.dart';

/// All user-facing text, in Arabic (default) and English.
///
/// Plain getters keep every string checked at compile time: a missing
/// translation is a build error, not a blank label.
class S {
  const S(this.isArabic);

  final bool isArabic;

  String _(String ar, String en) => isArabic ? ar : en;

  // ---------------------------------------------------------------- App
  String get appName => _('مصروفي', 'Masroofy');
  String get tagline => _('فلوسك تحت السيطرة', 'Your money, under control');

  // ---------------------------------------------------------------- Common
  String get save => _('حفظ', 'Save');
  String get cancel => _('إلغاء', 'Cancel');
  String get delete => _('حذف', 'Delete');
  String get edit => _('تعديل', 'Edit');
  String get add => _('إضافة', 'Add');
  String get done => _('تم', 'Done');
  String get next => _('التالي', 'Next');
  String get skip => _('تخطي', 'Skip');
  String get retry => _('حاول تاني', 'Try again');
  String get close => _('إغلاق', 'Close');
  String get confirm => _('تأكيد', 'Confirm');
  String get seeAll => _('عرض الكل', 'See all');
  String get search => _('بحث', 'Search');
  String get today => _('النهارده', 'Today');
  String get yesterday => _('امبارح', 'Yesterday');
  String get amount => _('المبلغ', 'Amount');
  String get typeLabel => _('النوع', 'Type');
  String get note => _('ملاحظة', 'Note');
  String get noteHint => _('اكتب ملاحظة (اختياري)', 'Add a note (optional)');
  String get name => _('الاسم', 'Name');
  String get date => _('التاريخ', 'Date');
  String get category => _('التصنيف', 'Category');
  String get categories => _('التصنيفات', 'Categories');
  String get wallet => _('المحفظة', 'Wallet');
  String get color => _('اللون', 'Color');
  String get icon => _('الأيقونة', 'Icon');
  String get optional => _('اختياري', 'Optional');
  String get required => _('مطلوب', 'Required');
  String get invalidAmount => _('اكتب مبلغ صحيح', 'Enter a valid amount');
  String amountTooLarge(String max) =>
      _('أقصى مبلغ مسموح $max', 'The maximum amount is $max');
  String get deleted => _('اتحذف', 'Deleted');
  String get undo => _('تراجع', 'Undo');
  String get saved => _('اتحفظ', 'Saved');
  String get somethingWrong =>
      _('حصلت مشكلة، حاول تاني', 'Something went wrong, please try again');
  String get noInternet => _('مفيش اتصال بالإنترنت', 'No internet connection');
  String get offlineNote => _(
      'أنت أوفلاين — هنسجل كل حاجة ونرفعها أول ما النت يرجع',
      "You're offline — changes sync as soon as you're back online");
  String get all => _('الكل', 'All');
  String get none => _('ولا حاجة', 'None');
  String get from => _('من', 'From');
  String get to => _('إلى', 'To');
  String get perMonth => _('/شهر', '/mo');
  String get days => _('يوم', 'days');
  String get left => _('فاضل', 'left');
  String get of => _('من', 'of');
  String get deleteConfirmTitle => _('متأكد؟', 'Are you sure?');
  String get deleteConfirmBody =>
      _('مش هتقدر ترجع في الخطوة دي.', "This can't be undone.");
  String get dueToday => _('النهارده', 'Due today');
  String get tomorrow => _('بكرة', 'Tomorrow');
  String inDays(int n) => _('بعد $n يوم', 'in $n days');
  String daysAgo(int n) => _('من $n يوم', '$n days ago');
  String daysLeftCount(int n) =>
      _(n == 1 ? 'فاضل يوم' : 'فاضل $n يوم', n == 1 ? '1 day left' : '$n days left');

  // ---------------------------------------------------------------- Types
  String get expense => _('مصروف', 'Expense');
  String get income => _('دخل', 'Income');
  String get transfer => _('تحويل', 'Transfer');
  String get expenses => _('المصروفات', 'Expenses');
  String get incomes => _('الدخل', 'Income');
  String txType(TxType t) => switch (t) {
        TxType.expense => expense,
        TxType.income => income,
        TxType.transfer => transfer,
      };

  // ---------------------------------------------------------------- Onboarding
  String get onb1Title => _('كل جنيه في مكانه', 'Every pound in its place');
  String get onb1Body => _(
      'سجّل مصاريفك ودخلك في ثانيتين، بالكتابة أو بصوتك أو من رسالة البنك.',
      'Log spending and income in seconds — type it, say it, or paste the bank SMS.');
  String get onb2Title => _('ميزانيات وأهداف', 'Budgets & goals');
  String get onb2Body => _(
      'حط حدود لكل تصنيف، وحوّش لأهدافك، وتابع جمعياتك وسلفك من مكان واحد.',
      'Set limits per category, save for goals, and track gameyas and debts in one place.');
  String get onb3Title => _('اعرف فلوسك بتروح فين', 'See where it goes');
  String get onb3Body => _(
      'تقارير ورسوم وتحليلات ذكية بتقولك تعمل إيه عشان توفر أكتر.',
      'Reports, charts and smart insights that tell you how to save more.');
  String get getStarted => _('يلا نبدأ', "Let's start");

  // ---------------------------------------------------------------- Auth
  String get welcomeBack => _('أهلاً بيك تاني 👋', 'Welcome back 👋');
  String get createAccount => _('اعمل حساب جديد', 'Create your account');
  String get loginSubtitle =>
      _('سجّل دخولك وكمّل من مكان ما وقفت', 'Sign in to pick up where you left off');
  String get signupSubtitle => _('حسابك بيحفظ بياناتك على كل أجهزتك',
      'Your account keeps your data synced on every device');
  String get email => _('الإيميل', 'Email');
  String get password => _('كلمة السر', 'Password');
  String get confirmPassword => _('تأكيد كلمة السر', 'Confirm password');
  String get displayName => _('اسمك', 'Your name');
  String get login => _('تسجيل الدخول', 'Sign in');
  String get signup => _('إنشاء حساب', 'Sign up');
  String get noAccount => _('معندكش حساب؟', "Don't have an account?");
  String get haveAccount => _('عندك حساب؟', 'Already have an account?');
  String get forgotPassword => _('نسيت كلمة السر؟', 'Forgot password?');
  String get resetSent => _('بعتنالك لينك لتغيير كلمة السر على الإيميل',
      'We sent a password reset link to your email');
  String get enterEmailFirst =>
      _('اكتب الإيميل الأول', 'Enter your email first');
  String get invalidEmail => _('الإيميل مش صحيح', 'Enter a valid email');
  String get weakPassword => _('كلمة السر لازم ٦ حروف على الأقل',
      'Password must be at least 6 characters');
  String get passwordsDontMatch =>
      _('كلمتين السر مش زي بعض', "Passwords don't match");
  String get emailInUse =>
      _('الإيميل ده مستخدم قبل كده', 'This email is already registered');
  String get wrongCredentials =>
      _('الإيميل أو كلمة السر غلط', 'Wrong email or password');
  String get tooManyRequests => _('محاولات كتير، استنى شوية وجرب تاني',
      'Too many attempts. Please wait and try again');
  String get logout => _('تسجيل الخروج', 'Sign out');
  String get logoutConfirm =>
      _('عايز تسجل خروج؟', 'Do you want to sign out?');

  // ---------------------------------------------------------------- Lock
  String get appLocked => _('التطبيق مقفول', 'App locked');
  String get unlockReason =>
      _('افتح مصروفي ببصمتك', 'Unlock Masroofy with your fingerprint');
  String get unlock => _('افتح', 'Unlock');
  String get biometricUnavailable => _(
      'البصمة مش متاحة على الجهاز ده', 'Biometrics are not available on this device');

  // ---------------------------------------------------------------- Navigation
  String get home => _('الرئيسية', 'Home');
  String get transactions => _('المعاملات', 'Transactions');
  String get stats => _('التقارير', 'Reports');
  String get more => _('المزيد', 'More');

  // ---------------------------------------------------------------- Home
  String get goodMorning => _('صباح الخير', 'Good morning');
  String get goodEvening => _('مساء الخير', 'Good evening');
  String get totalBalance => _('إجمالي الرصيد', 'Total balance');
  String get thisMonth => _('الشهر ده', 'This month');
  String get recentTransactions => _('آخر المعاملات', 'Recent transactions');
  String get noTransactionsYet => _('لسه مفيش معاملات', 'No transactions yet');
  String get noTransactionsHint => _('اضغط + وسجل أول مصروف ليك',
      'Tap + to log your first expense');
  String get upcomingPayments => _('مدفوعات جاية', 'Upcoming payments');
  String get smartInsights => _('تحليلات ذكية', 'Smart insights');
  String get budgetsOverview => _('الميزانيات', 'Budgets');
  String get quickAccess => _('وصول سريع', 'Quick access');
  String get todaySpent => _('صرفت النهارده', 'Spent today');
  String get hideBalances => _('إخفاء المبالغ', 'Hide amounts');
  String get showBalances => _('إظهار المبالغ', 'Show amounts');
  String get marketRates => _('أسعار السوق', 'Market rates');

  // ---------------------------------------------------------------- Add / edit
  String get newTransaction => _('معاملة جديدة', 'New transaction');
  String get editTransaction => _('تعديل المعاملة', 'Edit transaction');
  String get fromWallet => _('من محفظة', 'From wallet');
  String get toWallet => _('إلى محفظة', 'To wallet');
  String get sameWalletError => _('اختار محفظتين مختلفتين',
      'Pick two different wallets');
  String get pickCategory => _('اختار تصنيف', 'Pick a category');
  String get transactionSaved => _('اتسجلت ✓', 'Saved ✓');
  String get transactionDeleted => _('المعاملة اتحذفت', 'Transaction deleted');
  String get smartAdd => _('إضافة ذكية', 'Smart add');
  String get smartAddHint => _('مثال: صرفت 150 أكل في كشري التحرير',
      'e.g. spent 150 on lunch at Koshary');
  String get smartAddSubtitle => _(
      'اكتب أو اتكلم بطريقتك، وإحنا نفهم المبلغ والتصنيف',
      'Type or speak naturally — we work out the amount and category');
  String get speakNow => _('اتكلم دلوقتي...', 'Listening...');
  String get tapToSpeak => _('اضغط واتكلم', 'Tap to speak');
  String get micUnavailable => _('الميكروفون أو التعرف على الكلام مش متاح',
      'Microphone or speech recognition unavailable');
  String get pasteSms => _('رسالة البنك', 'Bank SMS');
  String get pasteSmsTitle =>
      _('سجّل من رسالة البنك أو المحفظة', 'Log from a bank or wallet SMS');
  String get pasteSmsHint => _(
      'الصق رسالة البنك أو فودافون كاش أو إنستاباي هنا',
      'Paste a bank, Vodafone Cash or InstaPay message here');
  String get pasteFromClipboard => _('لصق', 'Paste');
  String get smsNotRecognized => _(
      'معرفناش نقرا الرسالة دي، جرب رسالة خصم أو إيداع',
      "Couldn't read that message — try a debit or deposit SMS");
  String get understood => _('فهمنا كده:', "Here's what we got:");
  String get reviewAndSave => _('راجع واحفظ', 'Review & save');
  String get needAmount =>
      _('مش لاقيين مبلغ، اكتبه بالأرقام', "Couldn't find an amount — add a number");
  String get atmTransferNote => _('سحب من ماكينة ATM', 'ATM withdrawal');
  String budgetAlertAfterSave(String name, int pct) => _(
      'تنبيه: ميزانية "$name" وصلت $pct٪', 'Heads up: "$name" budget is at $pct%');

  // ---------------------------------------------------------------- Transactions
  String get searchHint => _('دوّر بملاحظة أو تصنيف أو مبلغ',
      'Search notes, categories or amounts');
  String get filters => _('فلترة', 'Filters');
  String get clearFilters => _('مسح الفلاتر', 'Clear filters');
  String get apply => _('تطبيق', 'Apply');
  String get dateRange => _('الفترة', 'Date range');
  String get anyDate => _('أي وقت', 'Any time');
  String get noResults => _('مفيش نتايج', 'No results');
  String get noResultsHint =>
      _('جرب تغير البحث أو الفلاتر', 'Try a different search or filters');
  String resultsCount(int n) => _('$n معاملة', '$n transactions');
  String get export => _('تصدير', 'Export');
  String get exportCsv => _('تصدير Excel (CSV)', 'Export to Excel (CSV)');
  String get exportDone => _('الملف جاهز', 'File ready');
  String get nothingToExport => _('مفيش معاملات للتصدير', 'Nothing to export');

  // ---------------------------------------------------------------- Stats
  String get overview => _('نظرة عامة', 'Overview');
  String get spendingByCategory => _('المصروف حسب التصنيف', 'Spending by category');
  String get incomeByCategory => _('الدخل حسب التصنيف', 'Income by category');
  String get last6Months => _('آخر ٦ شهور', 'Last 6 months');
  String get dailySpending => _('المصروف اليومي', 'Daily spending');
  String get net => _('الصافي', 'Net');
  String get savingsRate => _('نسبة التوفير', 'Savings rate');
  String get avgPerDay => _('المتوسط اليومي', 'Daily average');
  String get noDataForPeriod =>
      _('مفيش بيانات للفترة دي', 'No data for this period');
  String transactionsCount(int n) => _('$n معاملة', '$n transactions');

  // ---------------------------------------------------------------- More
  String get planning => _('التخطيط', 'Planning');
  String get tools => _('أدوات', 'Tools');
  String get settings => _('الإعدادات', 'Settings');
  String get budgets => _('الميزانيات', 'Budgets');
  String get goals => _('أهداف الادخار', 'Savings goals');
  String get debts => _('السلف والديون', 'Debts & loans');
  String get gameyas => _('الجمعيات', 'Gameyas');
  String get subscriptions => _('الاشتراكات', 'Subscriptions');
  String get wallets => _('المحافظ', 'Wallets');
  String get rates => _('العملات والدهب', 'Currency & gold');

  // ---------------------------------------------------------------- Budgets
  String get newBudget => _('ميزانية جديدة', 'New budget');
  String get editBudget => _('تعديل الميزانية', 'Edit budget');
  String get monthlyBudget => _('شهرية', 'Monthly');
  String get occasionBudget => _('مناسبة', 'Occasion');
  String get budgetLimit => _('الحد', 'Limit');
  String get budgetCategoriesHint => _('سيبها فاضية عشان تشمل كل المصاريف',
      'Leave empty to include all expenses');
  String get allExpenses => _('كل المصاريف', 'All expenses');
  String get noBudgets => _('مفيش ميزانيات لسه', 'No budgets yet');
  String get noBudgetsHint => _('حط حد للصرف وإحنا ننبهك قبل ما تعدّيه',
      "Set a spending limit and we'll warn you before you pass it");
  String get templates => _('قوالب جاهزة', 'Templates');
  String get ramadan => _('رمضان', 'Ramadan');
  String get eid => _('العيد', 'Eid');
  String get backToSchool => _('المدارس', 'Back to school');
  String get summerTrip => _('المصيف', 'Summer trip');
  String spentOf(String spent, String total) =>
      _('$spent من $total', '$spent of $total');
  String overBy(String v) => _('عدّيت بـ $v', 'Over by $v');
  String remainingAmount(String v) => _('فاضل $v', '$v left');
  String perDayAllowance(String v) =>
      _('تقدر تصرف $v في اليوم', 'You can spend $v/day');
  String get finished => _('خلصت', 'Ended');
  String get upcoming => _('جاية', 'Upcoming');
  String get startDate => _('تاريخ البداية', 'Start date');
  String get endDate => _('تاريخ النهاية', 'End date');

  // ---------------------------------------------------------------- Goals
  String get newGoal => _('هدف جديد', 'New goal');
  String get editGoal => _('تعديل الهدف', 'Edit goal');
  String get targetAmount => _('المبلغ المطلوب', 'Target amount');
  String get savedSoFar => _('حوّشت لحد دلوقتي', 'Saved so far');
  String get deadline => _('الموعد المستهدف', 'Target date');
  String get deposit => _('إيداع', 'Deposit');
  String get withdraw => _('سحب', 'Withdraw');
  String get noGoals => _('مفيش أهداف لسه', 'No goals yet');
  String get noGoalsHint => _('موبايل جديد؟ عربية؟ جواز؟ ابدأ حوّش من النهارده',
      'New phone? A car? Start saving today');
  String monthlyToReach(String v) =>
      _('محتاج تحوّش $v في الشهر', 'Save $v a month to make it');
  String get goalCompleted => _('مبروك! وصلت لهدفك 🎉', 'Goal reached! 🎉');

  // ---------------------------------------------------------------- Debts
  String get newDebt => _('سلفة جديدة', 'New debt');
  String get editDebt => _('تعديل', 'Edit');
  String get iLent => _('سلّفت حد', 'I lent');
  String get iBorrowed => _('اتسلفت من حد', 'I borrowed');
  String get owedToMe => _('ليّا عند الناس', 'Owed to me');
  String get iOwe => _('عليّا للناس', 'I owe');
  String get person => _('الشخص', 'Person');
  String get dueDate => _('ميعاد السداد', 'Due date');
  String get recordPayment => _('سجل سداد', 'Record payment');
  String get settled => _('اتسددت', 'Settled');
  String get overdue => _('متأخرة', 'Overdue');
  String get noDebts => _('مفيش سلف', 'No debts');
  String get noDebtsHint => _('سجّل اللي ليك واللي عليك وإحنا نفكرك',
      "Track who owes whom and we'll remind you");
  String paidOf(String paid, String total) =>
      _('اتدفع $paid من $total', '$paid of $total paid');

  // ---------------------------------------------------------------- Gameya
  String get newGameya => _('جمعية جديدة', 'New gameya');
  String get gameyaExplain => _(
      'كل شهر كل الأعضاء بيدفعوا القسط، وواحد بياخد القبضة.',
      'Every month each member pays the installment and one member collects the pot.');
  String get monthlyInstallment => _('القسط الشهري', 'Monthly installment');
  String get membersCount => _('عدد الأعضاء', 'Members');
  String get myTurn => _('دوري', 'My turn');
  String get firstMonth => _('أول شهر', 'First month');
  String get payout => _('القبضة', 'Payout');
  String get payoutDate => _('ميعاد قبضك', 'Your payout');
  String get markPaid => _('دفعت القسط', 'Mark paid');
  String get markReceived => _('قبضت', 'Mark received');
  String get received => _('اتقبضت', 'Received');
  String roundOf(int r, int n) => _('الشهر $r من $n', 'Round $r of $n');
  String get noGameyas => _('مفيش جمعيات', 'No gameyas');
  String get noGameyasHint => _('تابع أقساطك ودورك في الجمعية بسهولة',
      'Track installments and your turn easily');
  String unpaidInstallments(int n) =>
      _('عليك $n قسط', '$n installment(s) due');
  String get allPaid => _('كل الأقساط مدفوعة', 'All installments paid');
  String get turnMustBeValid =>
      _('الدور لازم يكون بين ١ وعدد الأعضاء', 'Turn must be between 1 and members');

  // ---------------------------------------------------------------- Subscriptions
  String get newSubscription => _('اشتراك جديد', 'New subscription');
  String get editSubscription => _('تعديل الاشتراك', 'Edit subscription');
  String get frequency => _('التكرار', 'Frequency');
  String get weekly => _('أسبوعي', 'Weekly');
  String get monthly => _('شهري', 'Monthly');
  String get yearly => _('سنوي', 'Yearly');
  String frequencyName(Frequency f) => switch (f) {
        Frequency.weekly => weekly,
        Frequency.monthly => monthly,
        Frequency.yearly => yearly,
      };
  String get nextPayment => _('الدفعة الجاية', 'Next payment');
  String get remindBefore => _('فكرني قبلها', 'Remind me before');
  String remindDays(int n) => n == 0
      ? _('في نفس اليوم', 'On the day')
      : _('قبلها بـ $n يوم', '$n day(s) before');
  String get active => _('شغال', 'Active');
  String get paused => _('متوقف', 'Paused');
  String get monthlyCost => _('التكلفة الشهرية', 'Monthly cost');
  String get noSubscriptions => _('مفيش اشتراكات', 'No subscriptions');
  String get noSubscriptionsHint => _(
      'ضيف نتفليكس، النت، الجيم... وإحنا نسجلهم لوحدهم كل مرة',
      "Add Netflix, internet, gym... we'll log each payment automatically");
  String get autoLogged => _('بيتسجل تلقائي', 'Logged automatically');
  String subscriptionNote(String name) => _('اشتراك: $name', 'Subscription: $name');

  // ---------------------------------------------------------------- Wallets
  String get newWallet => _('محفظة جديدة', 'New wallet');
  String get editWallet => _('تعديل المحفظة', 'Edit wallet');
  String get initialBalance => _('الرصيد الافتتاحي', 'Opening balance');
  String get walletType => _('النوع', 'Type');
  String get cash => _('كاش', 'Cash');
  String walletTypeName(WalletType t) => switch (t) {
        WalletType.cash => _('كاش', 'Cash'),
        WalletType.bank => _('حساب بنكي', 'Bank account'),
        WalletType.card => _('كارت', 'Card'),
        WalletType.mobileWallet => _('محفظة موبايل', 'Mobile wallet'),
        WalletType.other => _('أخرى', 'Other'),
      };
  String get defaultWalletNote =>
      _('المحفظة الأساسية مينفعش تتحذف', "The main wallet can't be deleted");
  String get walletHasTransactions => _(
      'المحفظة دي عليها معاملات. هتفضل المعاملات موجودة بس مش هتظهر في محفظة.',
      'This wallet has transactions. They will stay but without a wallet.');
  String get transferBetweenWallets =>
      _('تحويل بين المحافظ', 'Transfer between wallets');

  // ---------------------------------------------------------------- Categories
  String get newCategory => _('تصنيف جديد', 'New category');
  String get editCategory => _('تعديل التصنيف', 'Edit category');
  String get customCategories => _('تصنيفاتك', 'Your categories');
  String get builtInCategories => _('التصنيفات الأساسية', 'Built-in categories');
  String get categoryType => _('نوع التصنيف', 'Category type');

  // ---------------------------------------------------------------- Rates
  String get exchangeRates => _('أسعار العملات', 'Exchange rates');
  String get goldPrices => _('أسعار الدهب', 'Gold prices');
  String get perGram => _('للجرام', 'per gram');
  String get gold24 => _('عيار ٢٤', '24K');
  String get gold21 => _('عيار ٢١', '21K');
  String get gold18 => _('عيار ١٨', '18K');
  String get goldPound => _('الجنيه الدهب', 'Gold pound');
  String get converter => _('محوّل العملات', 'Converter');
  String get lastUpdated => _('آخر تحديث', 'Last updated');
  String get ratesDisclaimer => _(
      'أسعار استرشادية من مصادر عالمية، وممكن تختلف عن أسعار البنوك والصاغة.',
      'Indicative global prices; banks and jewellers may differ.');
  String currencyName(String code) => switch (code) {
        'EGP' => _('جنيه مصري', 'Egyptian Pound'),
        'USD' => _('دولار أمريكي', 'US Dollar'),
        'EUR' => _('يورو', 'Euro'),
        'GBP' => _('جنيه إسترليني', 'British Pound'),
        'SAR' => _('ريال سعودي', 'Saudi Riyal'),
        'AED' => _('درهم إماراتي', 'UAE Dirham'),
        'KWD' => _('دينار كويتي', 'Kuwaiti Dinar'),
        'QAR' => _('ريال قطري', 'Qatari Riyal'),
        _ => code,
      };

  // ---------------------------------------------------------------- Settings
  String get appearance => _('الشكل', 'Appearance');
  String get theme => _('الثيم', 'Theme');
  String get themeSystem => _('حسب الجهاز', 'System');
  String get themeLight => _('فاتح', 'Light');
  String get themeDark => _('غامق', 'Dark');
  String get language => _('اللغة', 'Language');
  String get currency => _('العملة', 'Currency');
  String get security => _('الأمان', 'Security');
  String get biometricLock => _('القفل بالبصمة', 'Biometric lock');
  String get biometricLockHint => _('اطلب البصمة كل ما تفتح التطبيق',
      'Ask for fingerprint / face when opening the app');
  String get notifications => _('الإشعارات', 'Notifications');
  String get billReminders => _('تذكير المدفوعات', 'Payment reminders');
  String get billRemindersHint => _('الاشتراكات والسلف والجمعيات',
      'Subscriptions, debts and gameyas');
  String get dailyReminder => _('تذكير يومي', 'Daily reminder');
  String get dailyReminderHint => _('كل يوم 9 بالليل نفكرك تسجل مصاريفك',
      'A 9 PM nudge to log the day\'s spending');
  String get notificationsDenied => _('فعّل الإشعارات من إعدادات الموبايل',
      'Enable notifications in system settings');
  String get data => _('البيانات', 'Data');
  String get account => _('الحساب', 'Account');
  String get about => _('عن التطبيق', 'About');
  String version(String v) => _('الإصدار $v', 'Version $v');
  String get developedBy => 'By M.Riash';
  String get developer => _('المطوّر', 'Developer');
  String get portfolio => _('أعمالي (البورتفوليو)', 'Portfolio');
  String get couldNotOpenLink => _('مقدرناش نفتح الرابط', 'Could not open the link');

  // ---------------------------------------------------------------- Updates
  String get checkForUpdates => _('تحقق من التحديثات', 'Check for updates');
  String get checkingForUpdates => _('بندوّر على تحديث...', 'Checking for updates...');
  String get upToDate => _('عندك أحدث نسخة', 'You have the latest version');
  String get updateCheckFailed => _('مقدرناش نتأكد، اتأكد من النت وجرب تاني',
      'Could not check. Check your connection and try again');
  String updateAvailableTitle(String v) =>
      _('فيه نسخة جديدة $v', 'Version $v is available');
  String get updateAvailableBody => _(
      'نزّل النسخة الجديدة من صفحة التحميل وثبّتها فوق القديمة، بياناتك هتفضل زي ما هي.',
      'Download it from the download page and install it over this one. Your data stays as it is.');
  String get updateRequiredBody => _(
      'النسخة دي محتاجة تتحدث عشان تكمل تستخدم التطبيق. بياناتك هتفضل زي ما هي.',
      'This version needs an update before you can keep using the app. Your data stays as it is.');
  String get whatsNew => _('الجديد', 'What\'s new');
  String get updateNow => _('تحديث', 'Update');
  String get later => _('بعدين', 'Later');
  String get updateChannel => _('التحديثات', 'Updates');
  String get updateNotificationTitle =>
      _('نسخة جديدة من مصروفي', 'A new Masroofy version');
  String updateNotificationBody(String v) =>
      _('الإصدار $v نزل، دوس هنا عشان تحمّله', 'Version $v is out. Tap to download it');

  // ---------------------------------------------------------------- Notifications
  String get reminderChannel => _('التذكيرات', 'Reminders');
  String subscriptionReminderTitle(String name) =>
      _('اشتراك $name قرّب', '$name is due soon');
  String subscriptionReminderBody(String amount, String when) =>
      _('هيتخصم $amount $when', '$amount will be charged $when');
  String debtReminderTitle(String person) =>
      _('ميعاد سلفة $person النهارده', 'Debt with $person is due today');
  String debtReminderBody(String amount) =>
      _('المتبقي $amount', '$amount remaining');
  String gameyaReminderTitle(String name) =>
      _('قسط جمعية $name', '$name installment');
  String gameyaReminderBody(String amount) =>
      _('متنساش تدفع $amount النهارده', "Don't forget to pay $amount today");
  String get dailyReminderTitle =>
      _('سجلت مصاريف النهارده؟ ✍️', 'Logged today\'s spending? ✍️');
  String get dailyReminderBody => _('ثانيتين بس وتبقى عارف فلوسك راحت فين',
      'Two seconds now saves guesswork later');

  // ---------------------------------------------------------------- Insights
  String insightBudgetOver(String name, String over) =>
      _('عدّيت ميزانية "$name" بـ $over', 'You passed the "$name" budget by $over');
  String insightBudgetNear(String name, int pct, String perDay) => _(
      'ميزانية "$name" وصلت $pct٪ — فاضلك $perDay في اليوم',
      '"$name" budget is at $pct% — $perDay/day left');
  String insightOverspending(String projected, String income) => _(
      'بالمعدل ده هتصرف $projected الشهر ده، أكتر من دخلك ($income)',
      'At this pace you\'ll spend $projected this month — more than your income ($income)');
  String insightSpendingUp(int pct) => _(
      'صرفك أعلى بـ $pct٪ من نفس الفترة الشهر اللي فات',
      'Spending is up $pct% vs the same days last month');
  String insightSpendingDown(int pct) => _(
      'برافو! صرفك أقل بـ $pct٪ من الشهر اللي فات 👏',
      'Nice! Spending is down $pct% vs last month 👏');
  String insightProjected(String v) =>
      _('متوقع تصرف حوالي $v الشهر ده', 'You\'re on track to spend about $v this month');
  String insightTopCategory(String cat, int pct) =>
      _('$cat واخد $pct٪ من مصروفك الشهر ده', '$cat is $pct% of your spending this month');
  String insightSavingsRate(int pct) => pct >= 0
      ? _('بتوفر $pct٪ من دخلك الشهر ده', 'You\'re saving $pct% of your income this month')
      : _('صرفك أكتر من دخلك الشهر ده', 'You\'re spending more than you earn this month');
  String insightSubscriptions(String v, int pct) => pct > 0
      ? _('اشتراكاتك بتكلفك $v في الشهر ($pct٪ من دخلك)',
          'Subscriptions cost $v/month ($pct% of income)')
      : _('اشتراكاتك بتكلفك $v في الشهر', 'Subscriptions cost $v/month');
  String insightNoSpend(int n) =>
      _('عديت $n يوم من غير ما تصرف حاجة الشهر ده 💪', '$n no-spend days this month 💪');
  String insightBiggest(String v, String what) =>
      _('أكبر مصروف الشهر ده: $v ($what)', 'Biggest expense this month: $v ($what)');
  String insightDebtsOverdue(int n) =>
      _('عندك $n سلفة عدى ميعادها', '$n debt(s) are past due');
  String insightGameyaDue(String name, String v) =>
      _('عليك $v لجمعية "$name"', 'You owe $v to the "$name" gameya');
  String get insightStart => _(
      'ابدأ سجّل مصاريفك وهنطلعلك تحليلات تساعدك توفر',
      'Start logging and we\'ll surface insights to help you save');

  // Account management
  String get accountSettings => _('إعدادات الحساب', 'Account settings');
  String get profile => _('الملف الشخصي', 'Profile');
  String get editName => _('تعديل الاسم', 'Edit name');
  String get nameRequired => _('اكتب اسمك', 'Enter your name');
  String get nameUpdated => _('الاسم اتغيّر ✓', 'Name updated ✓');
  String get changePassword => _('تغيير كلمة السر', 'Change password');
  String get currentPassword => _('كلمة السر الحالية', 'Current password');
  String get newPassword => _('كلمة السر الجديدة', 'New password');
  String get confirmNewPassword =>
      _('تأكيد كلمة السر الجديدة', 'Confirm new password');
  String get passwordChanged =>
      _('كلمة السر اتغيّرت ✓', 'Password changed ✓');
  String get samePassword => _('كلمة السر الجديدة لازم تكون مختلفة',
      'The new password must be different');
  String get wrongPassword =>
      _('كلمة السر الحالية غلط', 'Current password is incorrect');
  String get requiresRecentLogin => _(
      'لأمانك، اخرج وادخل تاني وبعدين جرّب',
      'For your security, sign out, sign in again and retry');
  String get changeEmail => _('تغيير الإيميل', 'Change email');
  String get newEmail => _('الإيميل الجديد', 'New email');
  String get sameEmail =>
      _('ده نفس إيميلك الحالي', 'That is already your email');
  String get changeEmailHint => _(
      'هنبعت لينك تأكيد على الإيميل الجديد، والإيميل مش هيتغيّر غير لما تفتحه.',
      "We'll send a confirmation link to the new address. Your email changes only after you open it.");
  String emailChangeSent(String email) => _(
      'بعتنا لينك التأكيد على $email — افتحه وبعدين ادخل بالإيميل الجديد',
      'Confirmation link sent to $email — open it, then sign in with the new email');
  String get sendLink => _('ابعت اللينك', 'Send link');
  String get emailVerified => _('الإيميل متأكد', 'Email verified');
  String get emailNotVerified => _('الإيميل مش متأكد', 'Email not verified');
  String get verifyEmail => _('تأكيد الإيميل', 'Verify email');
  String get verifyEmailHint => _(
      'أكّد إيميلك علشان تقدر ترجّع حسابك لو نسيت كلمة السر',
      'Verify your email so you can recover your account if you forget your password');
  String get verificationSent => _(
      'بعتنا لينك التأكيد على إيميلك، افتحه وارجع دوس "تحديث"',
      'Verification link sent — open it, then tap "Refresh"');
  String get refresh => _('تحديث', 'Refresh');
  String get stillNotVerified => _('لسه الإيميل مش متأكد',
      'Email is still not verified');
  String get resetByEmail =>
      _('ابعتلي لينك أغيّر بيه كلمة السر', 'Email me a reset link');
  String get resetByEmailHint => _('لو مش فاكر كلمة السر الحالية',
      "If you don't remember your current password");
  String memberSince(String date) =>
      _('معانا من $date', 'Member since $date');
  String get statTransactions => _('معاملة', 'Transactions');
  String get statDays => _('يوم تسجيل', 'Days logged');
  String get statWallets => _('محفظة', 'Wallets');
  String get dangerZone => _('منطقة الخطر', 'Danger zone');
  String get deleteAccount => _('حذف الحساب نهائيًا', 'Delete account');
  String get deleteAccountHint => _(
      'هيتمسح حسابك وكل بياناتك ومفيش رجوع',
      'Your account and all your data will be erased for good');
  String get deleteAccountWarning => _(
      'هيتمسح حسابك وكل معاملاتك ومحافظك وميزانياتك وأهدافك وديونك وجمعياتك واشتراكاتك نهائيًا. مفيش أي طريقة ترجّعهم.\n\nلو عايز نسخة، صدّر معاملاتك CSV الأول.',
      'Your account and every transaction, wallet, budget, goal, debt, gameya and subscription will be erased permanently. This cannot be undone.\n\nExport your transactions to CSV first if you want a copy.');
  String get typePasswordToConfirm =>
      _('اكتب كلمة السر للتأكيد', 'Enter your password to confirm');
  String get deleteForever => _('امسح نهائيًا', 'Delete forever');
  String get accountDeleted =>
      _('الحساب اتمسح. نتمنى نشوفك تاني 👋', 'Account deleted. Hope to see you again 👋');
  String get deleting => _('جاري الحذف…', 'Deleting…');
  String get needsInternet =>
      _('العملية دي محتاجة إنترنت', 'This needs an internet connection');
}
