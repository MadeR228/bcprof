// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class S {
  S();

  static S? _current;

  static S get current {
    assert(
      _current != null,
      'No instance of S was loaded. Try to initialize the S delegate before accessing S.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<S> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = S();
      S._current = instance;

      return instance;
    });
  }

  static S of(BuildContext context) {
    final instance = S.maybeOf(context);
    assert(
      instance != null,
      'No instance of S present in the widget tree. Did you add S.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static S? maybeOf(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  /// `Все смены (необязательно)`
  String get routeAllShifts {
    return Intl.message(
      'Все смены (необязательно)',
      name: 'routeAllShifts',
      desc: '',
      args: [],
    );
  }

  /// `Запросы на передачу рейса`
  String get driverHandoverIncoming {
    return Intl.message(
      'Запросы на передачу рейса',
      name: 'driverHandoverIncoming',
      desc: '',
      args: [],
    );
  }

  /// `Взять рейс`
  String get driverHandoverAccept {
    return Intl.message(
      'Взять рейс',
      name: 'driverHandoverAccept',
      desc: '',
      args: [],
    );
  }

  /// `Отправить запрос`
  String get driverHandoverSendRequest {
    return Intl.message(
      'Отправить запрос',
      name: 'driverHandoverSendRequest',
      desc: '',
      args: [],
    );
  }

  /// `Отказаться`
  String get driverHandoverReject {
    return Intl.message(
      'Отказаться',
      name: 'driverHandoverReject',
      desc: '',
      args: [],
    );
  }

  /// `Запрос на передачу рейса`
  String get driverHandoverRequested {
    return Intl.message(
      'Запрос на передачу рейса',
      name: 'driverHandoverRequested',
      desc: '',
      args: [],
    );
  }

  /// `Водитель принял рейс`
  String get driverHandoverAccepted {
    return Intl.message(
      'Водитель принял рейс',
      name: 'driverHandoverAccepted',
      desc: '',
      args: [],
    );
  }

  /// `Водитель отказался от рейса`
  String get driverHandoverRejected {
    return Intl.message(
      'Водитель отказался от рейса',
      name: 'driverHandoverRejected',
      desc: '',
      args: [],
    );
  }

  /// `Сообщить о задержке`
  String get driverDelayAction {
    return Intl.message(
      'Сообщить о задержке',
      name: 'driverDelayAction',
      desc: '',
      args: [],
    );
  }

  /// `Задержка {p0} мин`
  String driverDelayMinutes(Object p0) {
    return Intl.message(
      'Задержка $p0 мин',
      name: 'driverDelayMinutes',
      desc: '',
      args: [p0],
    );
  }

  /// `Повторять рейс`
  String get tripRepeat {
    return Intl.message(
      'Повторять рейс',
      name: 'tripRepeat',
      desc: '',
      args: [],
    );
  }

  /// `Повторять до`
  String get tripRepeatUntil {
    return Intl.message(
      'Повторять до',
      name: 'tripRepeatUntil',
      desc: '',
      args: [],
    );
  }

  /// `Дни рейса`
  String get tripRepeatWeekdays {
    return Intl.message(
      'Дни рейса',
      name: 'tripRepeatWeekdays',
      desc: '',
      args: [],
    );
  }

  /// `Удалить рейс? Он будет храниться в архиве 3 дня, затем удалится навсегда. Другие даты повторения не изменятся.`
  String get tripArchiveConfirm {
    return Intl.message(
      'Удалить рейс? Он будет храниться в архиве 3 дня, затем удалится навсегда. Другие даты повторения не изменятся.',
      name: 'tripArchiveConfirm',
      desc: '',
      args: [],
    );
  }

  /// `Рейс удалён. Через 3 дня он будет удалён из архива.`
  String get tripArchived {
    return Intl.message(
      'Рейс удалён. Через 3 дня он будет удалён из архива.',
      name: 'tripArchived',
      desc: '',
      args: [],
    );
  }

  /// `Сначала отмените текущий рейс, затем удалите его.`
  String get activeTripCannotBeArchived {
    return Intl.message(
      'Сначала отмените текущий рейс, затем удалите его.',
      name: 'activeTripCannotBeArchived',
      desc: '',
      args: [],
    );
  }

  /// `Предыдущий рейс`
  String get transportPreviousTrip {
    return Intl.message(
      'Предыдущий рейс',
      name: 'transportPreviousTrip',
      desc: '',
      args: [],
    );
  }

  /// `Следующий рейс`
  String get transportNextTrip {
    return Intl.message(
      'Следующий рейс',
      name: 'transportNextTrip',
      desc: '',
      args: [],
    );
  }

  /// `Сообщение пассажирам`
  String get driverDelayMessage {
    return Intl.message(
      'Сообщение пассажирам',
      name: 'driverDelayMessage',
      desc: '',
      args: [],
    );
  }

  /// `Отправить`
  String get driverDelaySend {
    return Intl.message(
      'Отправить',
      name: 'driverDelaySend',
      desc: '',
      args: [],
    );
  }

  /// `Уведомление о задержке отправлено пассажирам рейса`
  String get driverDelaySent {
    return Intl.message(
      'Уведомление о задержке отправлено пассажирам рейса',
      name: 'driverDelaySent',
      desc: '',
      args: [],
    );
  }

  /// `Задержка довоза`
  String get driverDelayNotification {
    return Intl.message(
      'Задержка довоза',
      name: 'driverDelayNotification',
      desc: '',
      args: [],
    );
  }

  /// `Передать рейс`
  String get driverHandoverAction {
    return Intl.message(
      'Передать рейс',
      name: 'driverHandoverAction',
      desc: '',
      args: [],
    );
  }

  /// `Выбранный водитель получит запрос на этот рейс. Назначение изменится только после его согласия.`
  String get driverHandoverHint {
    return Intl.message(
      'Выбранный водитель получит запрос на этот рейс. Назначение изменится только после его согласия.',
      name: 'driverHandoverHint',
      desc: '',
      args: [],
    );
  }

  /// `Запрос на передачу рейса отправлен`
  String get driverHandoverDone {
    return Intl.message(
      'Запрос на передачу рейса отправлен',
      name: 'driverHandoverDone',
      desc: '',
      args: [],
    );
  }

  /// `Другой водитель`
  String get driverReplacement {
    return Intl.message(
      'Другой водитель',
      name: 'driverReplacement',
      desc: '',
      args: [],
    );
  }

  /// `Других активных водителей нет`
  String get driverNoReplacement {
    return Intl.message(
      'Других активных водителей нет',
      name: 'driverNoReplacement',
      desc: '',
      args: [],
    );
  }

  /// `Рейс или водитель`
  String get handoverSearch {
    return Intl.message(
      'Рейс или водитель',
      name: 'handoverSearch',
      desc: '',
      args: [],
    );
  }

  /// `Полученные`
  String get handoverReceived {
    return Intl.message(
      'Полученные',
      name: 'handoverReceived',
      desc: '',
      args: [],
    );
  }

  /// `Отправленные`
  String get handoverSent {
    return Intl.message(
      'Отправленные',
      name: 'handoverSent',
      desc: '',
      args: [],
    );
  }

  /// `Ожидает ответа`
  String get handoverStatusPending {
    return Intl.message(
      'Ожидает ответа',
      name: 'handoverStatusPending',
      desc: '',
      args: [],
    );
  }

  /// `Принято`
  String get handoverStatusAccepted {
    return Intl.message(
      'Принято',
      name: 'handoverStatusAccepted',
      desc: '',
      args: [],
    );
  }

  /// `Отклонено`
  String get handoverStatusRejected {
    return Intl.message(
      'Отклонено',
      name: 'handoverStatusRejected',
      desc: '',
      args: [],
    );
  }

  /// `Срок истёк`
  String get handoverStatusExpired {
    return Intl.message(
      'Срок истёк',
      name: 'handoverStatusExpired',
      desc: '',
      args: [],
    );
  }

  /// `От: {p0}`
  String handoverFrom(Object p0) {
    return Intl.message('От: $p0', name: 'handoverFrom', desc: '', args: [p0]);
  }

  /// `Кому: {p0}`
  String handoverTo(Object p0) {
    return Intl.message('Кому: $p0', name: 'handoverTo', desc: '', args: [p0]);
  }

  /// `Ответ: {p0}`
  String handoverAnsweredOn(Object p0) {
    return Intl.message(
      'Ответ: $p0',
      name: 'handoverAnsweredOn',
      desc: '',
      args: [p0],
    );
  }

  /// `Рейс`
  String get handoverTrip {
    return Intl.message('Рейс', name: 'handoverTrip', desc: '', args: []);
  }

  /// `Дата или название рейса`
  String get handoverTripSearch {
    return Intl.message(
      'Дата или название рейса',
      name: 'handoverTripSearch',
      desc: '',
      args: [],
    );
  }

  /// `У вас нет запланированных рейсов на ближайшие недели`
  String get handoverNoTrips {
    return Intl.message(
      'У вас нет запланированных рейсов на ближайшие недели',
      name: 'handoverNoTrips',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы не найдены`
  String get handoverTripsNotFound {
    return Intl.message(
      'Рейсы не найдены',
      name: 'handoverTripsNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Запрос уже отправлен`
  String get handoverAlreadyAsked {
    return Intl.message(
      'Запрос уже отправлен',
      name: 'handoverAlreadyAsked',
      desc: '',
      args: [],
    );
  }

  /// `Действие доступно только для ваших незавершённых рейсов сегодня`
  String get driverTodayOnly {
    return Intl.message(
      'Действие доступно только для ваших незавершённых рейсов сегодня',
      name: 'driverTodayOnly',
      desc: '',
      args: [],
    );
  }

  /// `Рейс {p0} из {p1}`
  String driverTripSlidePosition(Object p0, Object p1) {
    return Intl.message(
      'Рейс $p0 из $p1',
      name: 'driverTripSlidePosition',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Пассажиры рейса`
  String get driverTripPassengers {
    return Intl.message(
      'Пассажиры рейса',
      name: 'driverTripPassengers',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · пассажиров: {p1}`
  String driverTripPassengerSubtitle(Object p0, Object p1) {
    return Intl.message(
      '$p0 · пассажиров: $p1',
      name: 'driverTripPassengerSubtitle',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Все люди`
  String get driverAllPeople {
    return Intl.message(
      'Все люди',
      name: 'driverAllPeople',
      desc: '',
      args: [],
    );
  }

  /// `Приступить к рейсу`
  String get driverStartTrip {
    return Intl.message(
      'Приступить к рейсу',
      name: 'driverStartTrip',
      desc: '',
      args: [],
    );
  }

  /// `Завершить рейс`
  String get driverCompleteTrip {
    return Intl.message(
      'Завершить рейс',
      name: 'driverCompleteTrip',
      desc: '',
      args: [],
    );
  }

  /// `Сначала завершите предыдущий рейс`
  String get driverPreviousTrip {
    return Intl.message(
      'Сначала завершите предыдущий рейс',
      name: 'driverPreviousTrip',
      desc: '',
      args: [],
    );
  }

  /// `Рабочий день идёт`
  String get driverWorkdayOn {
    return Intl.message(
      'Рабочий день идёт',
      name: 'driverWorkdayOn',
      desc: '',
      args: [],
    );
  }

  /// `Рабочий день не начат`
  String get driverWorkdayOff {
    return Intl.message(
      'Рабочий день не начат',
      name: 'driverWorkdayOff',
      desc: '',
      args: [],
    );
  }

  /// `с {p0}`
  String driverWorkdaySince(Object p0) {
    return Intl.message(
      'с $p0',
      name: 'driverWorkdaySince',
      desc: '',
      args: [p0],
    );
  }

  /// `геопозиция передаётся`
  String get driverLocationShared {
    return Intl.message(
      'геопозиция передаётся',
      name: 'driverLocationShared',
      desc: '',
      args: [],
    );
  }

  /// `геопозиция не передаётся`
  String get driverLocationNotShared {
    return Intl.message(
      'геопозиция не передаётся',
      name: 'driverLocationNotShared',
      desc: '',
      args: [],
    );
  }

  /// `Начать`
  String get driverWorkdayStart {
    return Intl.message(
      'Начать',
      name: 'driverWorkdayStart',
      desc: '',
      args: [],
    );
  }

  /// `Завершить`
  String get driverWorkdayFinish {
    return Intl.message(
      'Завершить',
      name: 'driverWorkdayFinish',
      desc: '',
      args: [],
    );
  }

  /// `рейсов: {p0} · выполнено {p1}`
  String driverDaySummary(Object p0, Object p1) {
    return Intl.message(
      'рейсов: $p0 · выполнено $p1',
      name: 'driverDaySummary',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Рейсы дня`
  String get driverDayTrips {
    return Intl.message(
      'Рейсы дня',
      name: 'driverDayTrips',
      desc: '',
      args: [],
    );
  }

  /// `Этот рейс сейчас нельзя начать`
  String get driverTripNotReady {
    return Intl.message(
      'Этот рейс сейчас нельзя начать',
      name: 'driverTripNotReady',
      desc: '',
      args: [],
    );
  }

  /// `Время отправления рейса ещё не наступило`
  String get driverTripTooEarly {
    return Intl.message(
      'Время отправления рейса ещё не наступило',
      name: 'driverTripTooEarly',
      desc: '',
      args: [],
    );
  }

  /// `Сначала начните рейс`
  String get driverTripNotStarted {
    return Intl.message(
      'Сначала начните рейс',
      name: 'driverTripNotStarted',
      desc: '',
      args: [],
    );
  }

  /// `Другие рейсы водителя в этот день`
  String get driverTripsThatDay {
    return Intl.message(
      'Другие рейсы водителя в этот день',
      name: 'driverTripsThatDay',
      desc: '',
      args: [],
    );
  }

  /// `Время нового рейса должно быть после последней остановки предыдущего.`
  String get driverTripsSequentialHint {
    return Intl.message(
      'Время нового рейса должно быть после последней остановки предыдущего.',
      name: 'driverTripsSequentialHint',
      desc: '',
      args: [],
    );
  }

  /// `Мои смены`
  String get scheduleHistory {
    return Intl.message(
      'Мои смены',
      name: 'scheduleHistory',
      desc: '',
      args: [],
    );
  }

  /// `Месяц графика`
  String get scheduleHistoryMonth {
    return Intl.message(
      'Месяц графика',
      name: 'scheduleHistoryMonth',
      desc: '',
      args: [],
    );
  }

  /// `Плановый график`
  String get scheduleHistoryPlanned {
    return Intl.message(
      'Плановый график',
      name: 'scheduleHistoryPlanned',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить график. Повторите попытку.`
  String get scheduleHistoryLoadFailed {
    return Intl.message(
      'Не удалось загрузить график. Повторите попытку.',
      name: 'scheduleHistoryLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Только смены`
  String get scheduleHistoryOnlyShifts {
    return Intl.message(
      'Только смены',
      name: 'scheduleHistoryOnlyShifts',
      desc: '',
      args: [],
    );
  }

  /// `На этот месяц смены не назначены.`
  String get scheduleHistoryEmpty {
    return Intl.message(
      'На этот месяц смены не назначены.',
      name: 'scheduleHistoryEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительная смена · {p0}`
  String scheduleHistoryExtra(Object p0) {
    return Intl.message(
      'Дополнительная смена · $p0',
      name: 'scheduleHistoryExtra',
      desc: '',
      args: [p0],
    );
  }

  /// `До начала работы`
  String get scheduleBeforeEmployment {
    return Intl.message(
      'До начала работы',
      name: 'scheduleBeforeEmployment',
      desc: '',
      args: [],
    );
  }

  /// `Редактировать место работы`
  String get workplaceEdit {
    return Intl.message(
      'Редактировать место работы',
      name: 'workplaceEdit',
      desc: '',
      args: [],
    );
  }

  /// `Место работы обновлено`
  String get workplaceUpdated {
    return Intl.message(
      'Место работы обновлено',
      name: 'workplaceUpdated',
      desc: '',
      args: [],
    );
  }

  /// `Другой`
  String get transportCustomType {
    return Intl.message(
      'Другой',
      name: 'transportCustomType',
      desc: '',
      args: [],
    );
  }

  /// `Время выезда подставляется по смене.\nУточните его с учётом дороги.`
  String get transportScheduleHint {
    return Intl.message(
      'Время выезда подставляется по смене.\nУточните его с учётом дороги.',
      name: 'transportScheduleHint',
      desc: '',
      args: [],
    );
  }

  /// `Название или тип автобуса`
  String get transportVehicleSearch {
    return Intl.message(
      'Название или тип автобуса',
      name: 'transportVehicleSearch',
      desc: '',
      args: [],
    );
  }

  /// `Все рейсы`
  String get transportAllTrips {
    return Intl.message(
      'Все рейсы',
      name: 'transportAllTrips',
      desc: '',
      args: [],
    );
  }

  /// `На работу`
  String get transportInbound {
    return Intl.message(
      'На работу',
      name: 'transportInbound',
      desc: '',
      args: [],
    );
  }

  /// `С работы`
  String get transportOutbound {
    return Intl.message(
      'С работы',
      name: 'transportOutbound',
      desc: '',
      args: [],
    );
  }

  /// `Микроавтобус`
  String get transportMinibus {
    return Intl.message(
      'Микроавтобус',
      name: 'transportMinibus',
      desc: '',
      args: [],
    );
  }

  /// `Автомобиль`
  String get transportCar {
    return Intl.message('Автомобиль', name: 'transportCar', desc: '', args: []);
  }

  /// `Название, вместимость и доступность для рейсов`
  String get transportVehicleHint {
    return Intl.message(
      'Название, вместимость и доступность для рейсов',
      name: 'transportVehicleHint',
      desc: '',
      args: [],
    );
  }

  /// `Выключите, чтобы скрыть автобус из новых назначений.`
  String get transportVehicleAvailability {
    return Intl.message(
      'Выключите, чтобы скрыть автобус из новых назначений.',
      name: 'transportVehicleAvailability',
      desc: '',
      args: [],
    );
  }

  /// `Место работы, смена, остановки и довоз в одном месте`
  String get transportTripHint {
    return Intl.message(
      'Место работы, смена, остановки и довоз в одном месте',
      name: 'transportTripHint',
      desc: '',
      args: [],
    );
  }

  /// `Рейс и смена`
  String get transportItinerary {
    return Intl.message(
      'Рейс и смена',
      name: 'transportItinerary',
      desc: '',
      args: [],
    );
  }

  /// `Водитель и автобус`
  String get transportCrew {
    return Intl.message(
      'Водитель и автобус',
      name: 'transportCrew',
      desc: '',
      args: [],
    );
  }

  /// `Расписание рейса`
  String get transportSchedule {
    return Intl.message(
      'Расписание рейса',
      name: 'transportSchedule',
      desc: '',
      args: [],
    );
  }

  /// `Имя, логин или телефон водителя`
  String get transportDriverSearch {
    return Intl.message(
      'Имя, логин или телефон водителя',
      name: 'transportDriverSearch',
      desc: '',
      args: [],
    );
  }

  /// `Показаны активные водители.`
  String get transportDriversHint {
    return Intl.message(
      'Показаны активные водители.',
      name: 'transportDriversHint',
      desc: '',
      args: [],
    );
  }

  /// `Все места работы`
  String get transportAnyWorkplace {
    return Intl.message(
      'Все места работы',
      name: 'transportAnyWorkplace',
      desc: '',
      args: [],
    );
  }

  /// `Дата начала смены`
  String get transportShiftDate {
    return Intl.message(
      'Дата начала смены',
      name: 'transportShiftDate',
      desc: '',
      args: [],
    );
  }

  /// `Дата выезда`
  String get transportDepartureDate {
    return Intl.message(
      'Дата выезда',
      name: 'transportDepartureDate',
      desc: '',
      args: [],
    );
  }

  /// `Время выезда`
  String get transportDepartureTime {
    return Intl.message(
      'Время выезда',
      name: 'transportDepartureTime',
      desc: '',
      args: [],
    );
  }

  /// `Пассажиры · {p0}`
  String transportPassengersCount(Object p0) {
    return Intl.message(
      'Пассажиры · $p0',
      name: 'transportPassengersCount',
      desc: '',
      args: [p0],
    );
  }

  /// `По графику на выбранную дату.`
  String get transportPassengersHint {
    return Intl.message(
      'По графику на выбранную дату.',
      name: 'transportPassengersHint',
      desc: '',
      args: [],
    );
  }

  /// `Выберите смену, чтобы увидеть пассажиров.`
  String get transportSelectShift {
    return Intl.message(
      'Выберите смену, чтобы увидеть пассажиров.',
      name: 'transportSelectShift',
      desc: '',
      args: [],
    );
  }

  /// `Имя, логин, телефон или адрес`
  String get transportPassengerSearch {
    return Intl.message(
      'Имя, логин, телефон или адрес',
      name: 'transportPassengerSearch',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить пассажиров. Повторите попытку.`
  String get transportPassengersError {
    return Intl.message(
      'Не удалось загрузить пассажиров. Повторите попытку.',
      name: 'transportPassengersError',
      desc: '',
      args: [],
    );
  }

  /// `На выбранную дату и смену пассажиров нет.`
  String get transportNoPassengers {
    return Intl.message(
      'На выбранную дату и смену пассажиров нет.',
      name: 'transportNoPassengers',
      desc: '',
      args: [],
    );
  }

  /// `Пассажиров: {p0}, мест в автобусе: {p1}. Проверьте вместимость.`
  String transportCapacityWarning(Object p0, Object p1) {
    return Intl.message(
      'Пассажиров: $p0, мест в автобусе: $p1. Проверьте вместимость.',
      name: 'transportCapacityWarning',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `У рейса пока нет остановок.`
  String get transportNoStops {
    return Intl.message(
      'У рейса пока нет остановок.',
      name: 'transportNoStops',
      desc: '',
      args: [],
    );
  }

  /// `Главный администратор`
  String get chiefAdministrator {
    return Intl.message(
      'Главный администратор',
      name: 'chiefAdministrator',
      desc: '',
      args: [],
    );
  }

  /// `Только главный администратор может управлять аккаунтами администраторов.`
  String get adminManagementForbidden {
    return Intl.message(
      'Только главный администратор может управлять аккаунтами администраторов.',
      name: 'adminManagementForbidden',
      desc: '',
      args: [],
    );
  }

  /// `Создавать администраторов и назначать административные роли через Excel нельзя. Используйте форму создания или редактирования аккаунта.`
  String get adminImportForbidden {
    return Intl.message(
      'Создавать администраторов и назначать административные роли через Excel нельзя. Используйте форму создания или редактирования аккаунта.',
      name: 'adminImportForbidden',
      desc: '',
      args: [],
    );
  }

  /// `Нельзя удалить, отключить или понизить последнего активного главного администратора.`
  String get lastChiefAdministrator {
    return Intl.message(
      'Нельзя удалить, отключить или понизить последнего активного главного администратора.',
      name: 'lastChiefAdministrator',
      desc: '',
      args: [],
    );
  }

  /// `У формулы нет сохранённого результата. Пересчитайте и сохраните файл в Excel перед импортом.`
  String get excelFormulaMissing {
    return Intl.message(
      'У формулы нет сохранённого результата. Пересчитайте и сохраните файл в Excel перед импортом.',
      name: 'excelFormulaMissing',
      desc: '',
      args: [],
    );
  }

  /// `В ячейке ошибка вычисления Excel. Исправьте её и сохраните файл перед импортом.`
  String get excelFormulaError {
    return Intl.message(
      'В ячейке ошибка вычисления Excel. Исправьте её и сохраните файл перед импортом.',
      name: 'excelFormulaError',
      desc: '',
      args: [],
    );
  }

  /// `Для кого назначить дату`
  String get salaryPaymentScope {
    return Intl.message(
      'Для кого назначить дату',
      name: 'salaryPaymentScope',
      desc: '',
      args: [],
    );
  }

  /// `Общая дата — все места работы`
  String get salaryPaymentGlobal {
    return Intl.message(
      'Общая дата — все места работы',
      name: 'salaryPaymentGlobal',
      desc: '',
      args: [],
    );
  }

  /// `Действует общая дата: {p0}`
  String salaryPaymentInherited(Object p0) {
    return Intl.message(
      'Действует общая дата: $p0',
      name: 'salaryPaymentInherited',
      desc: '',
      args: [p0],
    );
  }

  /// `История зарплаты`
  String get payrollHistory {
    return Intl.message(
      'История зарплаты',
      name: 'payrollHistory',
      desc: '',
      args: [],
    );
  }

  /// `Месяц отчёта`
  String get payrollReportMonth {
    return Intl.message(
      'Месяц отчёта',
      name: 'payrollReportMonth',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить отчёт. Повторите попытку.`
  String get payrollHistoryLoadFailed {
    return Intl.message(
      'Не удалось загрузить отчёт. Повторите попытку.',
      name: 'payrollHistoryLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `{p0} смен · {p1}`
  String payrollHistoryShifts(Object p0, Object p1) {
    return Intl.message(
      '$p0 смен · $p1',
      name: 'payrollHistoryShifts',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Начислено за смены`
  String get payrollShiftEarnings {
    return Intl.message(
      'Начислено за смены',
      name: 'payrollShiftEarnings',
      desc: '',
      args: [],
    );
  }

  /// `Отчёт рассчитан по сохранённым данным за выбранный месяц. Дата выплаты — план, а не подтверждение перевода.`
  String get payrollHistoryHint {
    return Intl.message(
      'Отчёт рассчитан по сохранённым данным за выбранный месяц. Дата выплаты — план, а не подтверждение перевода.',
      name: 'payrollHistoryHint',
      desc: '',
      args: [],
    );
  }

  /// `Выберите сотрудника из результатов поиска`
  String get overtimeSelectWorker {
    return Intl.message(
      'Выберите сотрудника из результатов поиска',
      name: 'overtimeSelectWorker',
      desc: '',
      args: [],
    );
  }

  /// `Объявления`
  String get announcementTitle {
    return Intl.message(
      'Объявления',
      name: 'announcementTitle',
      desc: '',
      args: [],
    );
  }

  /// `Написать объявление`
  String get announcementCompose {
    return Intl.message(
      'Написать объявление',
      name: 'announcementCompose',
      desc: '',
      args: [],
    );
  }

  /// `Сообщение администратора`
  String get announcementNotificationTitle {
    return Intl.message(
      'Сообщение администратора',
      name: 'announcementNotificationTitle',
      desc: '',
      args: [],
    );
  }

  /// `Сообщение`
  String get announcementMessage {
    return Intl.message(
      'Сообщение',
      name: 'announcementMessage',
      desc: '',
      args: [],
    );
  }

  /// `Введите сообщение: от 1 до 2000 символов.`
  String get announcementMessageRequired {
    return Intl.message(
      'Введите сообщение: от 1 до 2000 символов.',
      name: 'announcementMessageRequired',
      desc: '',
      args: [],
    );
  }

  /// `Кому отправить`
  String get announcementAudience {
    return Intl.message(
      'Кому отправить',
      name: 'announcementAudience',
      desc: '',
      args: [],
    );
  }

  /// `Всем пользователям`
  String get announcementAll {
    return Intl.message(
      'Всем пользователям',
      name: 'announcementAll',
      desc: '',
      args: [],
    );
  }

  /// `Рабочие, водители и администраторы с активным аккаунтом — без ограничений по работе и смене.`
  String get announcementAllHint {
    return Intl.message(
      'Рабочие, водители и администраторы с активным аккаунтом — без ограничений по работе и смене.',
      name: 'announcementAllHint',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось подготовить отправку. Проверьте получателей ещё раз.`
  String get announcementPrepareFailed {
    return Intl.message(
      'Не удалось подготовить отправку. Проверьте получателей ещё раз.',
      name: 'announcementPrepareFailed',
      desc: '',
      args: [],
    );
  }

  /// `Группе по работе / смене`
  String get announcementGroup {
    return Intl.message(
      'Группе по работе / смене',
      name: 'announcementGroup',
      desc: '',
      args: [],
    );
  }

  /// `Отдельным пользователям`
  String get announcementUsers {
    return Intl.message(
      'Отдельным пользователям',
      name: 'announcementUsers',
      desc: '',
      args: [],
    );
  }

  /// `Получат те, кто подходит под оба условия, даже если у них выходной внутри этапа цикла.`
  String get announcementGroupHint {
    return Intl.message(
      'Получат те, кто подходит под оба условия, даже если у них выходной внутри этапа цикла.',
      name: 'announcementGroupHint',
      desc: '',
      args: [],
    );
  }

  /// `Место работы`
  String get announcementWorkplace {
    return Intl.message(
      'Место работы',
      name: 'announcementWorkplace',
      desc: '',
      args: [],
    );
  }

  /// `Тип смены`
  String get announcementShift {
    return Intl.message(
      'Тип смены',
      name: 'announcementShift',
      desc: '',
      args: [],
    );
  }

  /// `Не ограничивать`
  String get announcementAny {
    return Intl.message(
      'Не ограничивать',
      name: 'announcementAny',
      desc: '',
      args: [],
    );
  }

  /// `Дата смены`
  String get announcementDate {
    return Intl.message(
      'Дата смены',
      name: 'announcementDate',
      desc: '',
      args: [],
    );
  }

  /// `Имя, логин или место работы`
  String get announcementSearch {
    return Intl.message(
      'Имя, логин или место работы',
      name: 'announcementSearch',
      desc: '',
      args: [],
    );
  }

  /// `Выбрано: {p0}`
  String announcementSelected(Object p0) {
    return Intl.message(
      'Выбрано: $p0',
      name: 'announcementSelected',
      desc: '',
      args: [p0],
    );
  }

  /// `Проверить получателей`
  String get announcementPreview {
    return Intl.message(
      'Проверить получателей',
      name: 'announcementPreview',
      desc: '',
      args: [],
    );
  }

  /// `Получатели: {p0}`
  String announcementRecipients(Object p0) {
    return Intl.message(
      'Получатели: $p0',
      name: 'announcementRecipients',
      desc: '',
      args: [p0],
    );
  }

  /// `Отправить ({p0})`
  String announcementSend(Object p0) {
    return Intl.message(
      'Отправить ($p0)',
      name: 'announcementSend',
      desc: '',
      args: [p0],
    );
  }

  /// `Объявление отправлено. Получателей: {p0}`
  String announcementSent(Object p0) {
    return Intl.message(
      'Объявление отправлено. Получателей: $p0',
      name: 'announcementSent',
      desc: '',
      args: [p0],
    );
  }

  /// `Отправленные объявления`
  String get announcementHistory {
    return Intl.message(
      'Отправленные объявления',
      name: 'announcementHistory',
      desc: '',
      args: [],
    );
  }

  /// `Пока нет отправленных объявлений`
  String get announcementNoHistory {
    return Intl.message(
      'Пока нет отправленных объявлений',
      name: 'announcementNoHistory',
      desc: '',
      args: [],
    );
  }

  /// `Нет активных пользователей по выбранным условиям.`
  String get announcementNoRecipients {
    return Intl.message(
      'Нет активных пользователей по выбранным условиям.',
      name: 'announcementNoRecipients',
      desc: '',
      args: [],
    );
  }

  /// `Выберите работу, смену с датой или отдельных пользователей.`
  String get announcementAudienceRequired {
    return Intl.message(
      'Выберите работу, смену с датой или отдельных пользователей.',
      name: 'announcementAudienceRequired',
      desc: '',
      args: [],
    );
  }

  /// `Список получателей изменился. Проверьте его заново перед отправкой.`
  String get announcementRecipientsChanged {
    return Intl.message(
      'Список получателей изменился. Проверьте его заново перед отправкой.',
      name: 'announcementRecipientsChanged',
      desc: '',
      args: [],
    );
  }

  /// `Этот запрос уже использован. Проверьте получателей для нового сообщения.`
  String get announcementRetryConflict {
    return Intl.message(
      'Этот запрос уже использован. Проверьте получателей для нового сообщения.',
      name: 'announcementRetryConflict',
      desc: '',
      args: [],
    );
  }

  /// `Сообщение сохранится в уведомлениях получателей.`
  String get announcementDeliveryHint {
    return Intl.message(
      'Сообщение сохранится в уведомлениях получателей.',
      name: 'announcementDeliveryHint',
      desc: '',
      args: [],
    );
  }

  /// `Повторить загрузку`
  String get announcementRetry {
    return Intl.message(
      'Повторить загрузку',
      name: 'announcementRetry',
      desc: '',
      args: [],
    );
  }

  /// `Месяц выплаты сверхчасов`
  String get overtimePaymentMonth {
    return Intl.message(
      'Месяц выплаты сверхчасов',
      name: 'overtimePaymentMonth',
      desc: '',
      args: [],
    );
  }

  /// `Переработка останется в графике дня работы. В зарплату она войдёт только в выбранном месяце.`
  String get overtimePaymentHint {
    return Intl.message(
      'Переработка останется в графике дня работы. В зарплату она войдёт только в выбранном месяце.',
      name: 'overtimePaymentHint',
      desc: '',
      args: [],
    );
  }

  /// `Сверхчасы к будущей выплате`
  String get overtimeDeferredTitle {
    return Intl.message(
      'Сверхчасы к будущей выплате',
      name: 'overtimeDeferredTitle',
      desc: '',
      args: [],
    );
  }

  /// `Уже начислены, но не включены в текущую сумму к выплате.`
  String get overtimeDeferredHint {
    return Intl.message(
      'Уже начислены, но не включены в текущую сумму к выплате.',
      name: 'overtimeDeferredHint',
      desc: '',
      args: [],
    );
  }

  /// `Выплата: {p0}`
  String overtimePaymentLabel(Object p0) {
    return Intl.message(
      'Выплата: $p0',
      name: 'overtimePaymentLabel',
      desc: '',
      args: [p0],
    );
  }

  /// `Дата выплаты зарплаты`
  String get salaryPaymentTitle {
    return Intl.message(
      'Дата выплаты зарплаты',
      name: 'salaryPaymentTitle',
      desc: '',
      args: [],
    );
  }

  /// `Зарплата за {p0}`
  String salaryPaymentFor(Object p0) {
    return Intl.message(
      'Зарплата за $p0',
      name: 'salaryPaymentFor',
      desc: '',
      args: [p0],
    );
  }

  /// `Дата места работы имеет приоритет над общей. Удаление отдельной даты возвращает общую. Это план выплаты, а не подтверждение выдачи денег.`
  String get salaryPaymentHint {
    return Intl.message(
      'Дата места работы имеет приоритет над общей. Удаление отдельной даты возвращает общую. Это план выплаты, а не подтверждение выдачи денег.',
      name: 'salaryPaymentHint',
      desc: '',
      args: [],
    );
  }

  /// `Дата пока не назначена`
  String get salaryPaymentUnset {
    return Intl.message(
      'Дата пока не назначена',
      name: 'salaryPaymentUnset',
      desc: '',
      args: [],
    );
  }

  /// `Убрать дату выплаты`
  String get salaryPaymentClear {
    return Intl.message(
      'Убрать дату выплаты',
      name: 'salaryPaymentClear',
      desc: '',
      args: [],
    );
  }

  /// `+{p0} сверхурочно`
  String scheduleOvertime(Object p0) {
    return Intl.message(
      '+$p0 сверхурочно',
      name: 'scheduleOvertime',
      desc: '',
      args: [p0],
    );
  }

  /// `Больничный`
  String get sickLeave {
    return Intl.message('Больничный', name: 'sickLeave', desc: '', args: []);
  }

  /// `Заявка на больничный`
  String get sickLeaveRequest {
    return Intl.message(
      'Заявка на больничный',
      name: 'sickLeaveRequest',
      desc: '',
      args: [],
    );
  }

  /// `Укажите первый и последний день больничного. График изменится после одобрения.`
  String get sickLeaveHint {
    return Intl.message(
      'Укажите первый и последний день больничного. График изменится после одобрения.',
      name: 'sickLeaveHint',
      desc: '',
      args: [],
    );
  }

  /// `Прикрепить фото документа`
  String get sickLeaveAttach {
    return Intl.message(
      'Прикрепить фото документа',
      name: 'sickLeaveAttach',
      desc: '',
      args: [],
    );
  }

  /// `Фото больничного`
  String get sickLeavePhoto {
    return Intl.message(
      'Фото больничного',
      name: 'sickLeavePhoto',
      desc: '',
      args: [],
    );
  }

  /// `JPEG, PNG или WebP, до 5 МБ`
  String get sickLeavePhotoLimit {
    return Intl.message(
      'JPEG, PNG или WebP, до 5 МБ',
      name: 'sickLeavePhotoLimit',
      desc: '',
      args: [],
    );
  }

  /// `Убрать фото`
  String get sickLeaveRemovePhoto {
    return Intl.message(
      'Убрать фото',
      name: 'sickLeaveRemovePhoto',
      desc: '',
      args: [],
    );
  }

  /// `Документ виден только вам и администраторам.`
  String get sickLeavePrivacy {
    return Intl.message(
      'Документ виден только вам и администраторам.',
      name: 'sickLeavePrivacy',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось открыть фото. Попробуйте ещё раз.`
  String get sickLeavePhotoFailed {
    return Intl.message(
      'Не удалось открыть фото. Попробуйте ещё раз.',
      name: 'sickLeavePhotoFailed',
      desc: '',
      args: [],
    );
  }

  /// `Проверьте даты больничного: конец не раньше начала, период до года.`
  String get sickLeaveInvalid {
    return Intl.message(
      'Проверьте даты больничного: конец не раньше начала, период до года.',
      name: 'sickLeaveInvalid',
      desc: '',
      args: [],
    );
  }

  /// `На эти даты уже есть заявка на больничный.`
  String get sickLeaveOverlap {
    return Intl.message(
      'На эти даты уже есть заявка на больничный.',
      name: 'sickLeaveOverlap',
      desc: '',
      args: [],
    );
  }

  /// `Заявка уже рассмотрена. Обновите список.`
  String get sickLeaveReviewed {
    return Intl.message(
      'Заявка уже рассмотрена. Обновите список.',
      name: 'sickLeaveReviewed',
      desc: '',
      args: [],
    );
  }

  /// `Есть более поздний цикл или другое место работы. Сначала согласуйте даты в графике.`
  String get sickLeaveCycleConflict {
    return Intl.message(
      'Есть более поздний цикл или другое место работы. Сначала согласуйте даты в графике.',
      name: 'sickLeaveCycleConflict',
      desc: '',
      args: [],
    );
  }

  /// `На время больничного смен не будет. Затем цикл продолжится со следующего типа смены.`
  String get sickLeaveResumeHint {
    return Intl.message(
      'На время больничного смен не будет. Затем цикл продолжится со следующего типа смены.',
      name: 'sickLeaveResumeHint',
      desc: '',
      args: [],
    );
  }

  /// `Последний день отсутствия`
  String get absenceThrough {
    return Intl.message(
      'Последний день отсутствия',
      name: 'absenceThrough',
      desc: '',
      args: [],
    );
  }

  /// `Не вышел на смену`
  String get noShow {
    return Intl.message(
      'Не вышел на смену',
      name: 'noShow',
      desc: '',
      args: [],
    );
  }

  /// `Отметить неявку`
  String get noShowMark {
    return Intl.message(
      'Отметить неявку',
      name: 'noShowMark',
      desc: '',
      args: [],
    );
  }

  /// `Отменить неявку`
  String get noShowUndo {
    return Intl.message(
      'Отменить неявку',
      name: 'noShowUndo',
      desc: '',
      args: [],
    );
  }

  /// `Смена и сверхурочные за эту дату не будут оплачиваться. Отметку можно отменить.`
  String get noShowConfirm {
    return Intl.message(
      'Смена и сверхурочные за эту дату не будут оплачиваться. Отметку можно отменить.',
      name: 'noShowConfirm',
      desc: '',
      args: [],
    );
  }

  /// `Скачать график PDF`
  String get scheduleExport {
    return Intl.message(
      'Скачать график PDF',
      name: 'scheduleExport',
      desc: '',
      args: [],
    );
  }

  /// `Новая заявка на больничный`
  String get notificationSickPending {
    return Intl.message(
      'Новая заявка на больничный',
      name: 'notificationSickPending',
      desc: '',
      args: [],
    );
  }

  /// `Больничный одобрен`
  String get notificationSickApproved {
    return Intl.message(
      'Больничный одобрен',
      name: 'notificationSickApproved',
      desc: '',
      args: [],
    );
  }

  /// `Заявка на больничный отклонена`
  String get notificationSickRejected {
    return Intl.message(
      'Заявка на больничный отклонена',
      name: 'notificationSickRejected',
      desc: '',
      args: [],
    );
  }

  /// `Применить`
  String get filtersApply {
    return Intl.message('Применить', name: 'filtersApply', desc: '', args: []);
  }

  /// `Редактировать даты`
  String get rotationEditInterruption {
    return Intl.message(
      'Редактировать даты',
      name: 'rotationEditInterruption',
      desc: '',
      args: [],
    );
  }

  /// `Эта запись об отсутствии или увольнении больше не существует. Обновите историю.`
  String get rotationInterruptionNotFound {
    return Intl.message(
      'Эта запись об отсутствии или увольнении больше не существует. Обновите историю.',
      name: 'rotationInterruptionNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Даты уже изменены. Обновите историю и откройте редактирование повторно.`
  String get rotationInterruptionChanged {
    return Intl.message(
      'Даты уже изменены. Обновите историю и откройте редактирование повторно.',
      name: 'rotationInterruptionChanged',
      desc: '',
      args: [],
    );
  }

  /// `Даты пересекаются со следующим циклом или его продолжение уже заменено. Выберите другой период, не затрагивающий следующие назначения.`
  String get rotationInterruptionOverlap {
    return Intl.message(
      'Даты пересекаются со следующим циклом или его продолжение уже заменено. Выберите другой период, не затрагивающий следующие назначения.',
      name: 'rotationInterruptionOverlap',
      desc: '',
      args: [],
    );
  }

  /// `Свернуть меню`
  String get collapseSidebar {
    return Intl.message(
      'Свернуть меню',
      name: 'collapseSidebar',
      desc: '',
      args: [],
    );
  }

  /// `Развернуть меню`
  String get expandSidebar {
    return Intl.message(
      'Развернуть меню',
      name: 'expandSidebar',
      desc: '',
      args: [],
    );
  }

  /// `Новая заявка`
  String get newRequest {
    return Intl.message('Новая заявка', name: 'newRequest', desc: '', args: []);
  }

  /// `Тип заявки`
  String get requestTypeFilter {
    return Intl.message(
      'Тип заявки',
      name: 'requestTypeFilter',
      desc: '',
      args: [],
    );
  }

  /// `Статус`
  String get requestStatusFilter {
    return Intl.message(
      'Статус',
      name: 'requestStatusFilter',
      desc: '',
      args: [],
    );
  }

  /// `Укажите сумму и отправьте на согласование`
  String get newAdvanceHint {
    return Intl.message(
      'Укажите сумму и отправьте на согласование',
      name: 'newAdvanceHint',
      desc: '',
      args: [],
    );
  }

  /// `Выйти в выходной на свою обычную смену`
  String get newShiftHint {
    return Intl.message(
      'Выйти в выходной на свою обычную смену',
      name: 'newShiftHint',
      desc: '',
      args: [],
    );
  }

  /// `Доступно после назначения места работы`
  String get newShiftUnavailable {
    return Intl.message(
      'Доступно после назначения места работы',
      name: 'newShiftUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Сообщите, когда начали раньше или закончили позже`
  String get newOvertimeHint {
    return Intl.message(
      'Сообщите, когда начали раньше или закончили позже',
      name: 'newOvertimeHint',
      desc: '',
      args: [],
    );
  }

  /// `Заявить сверхурочные`
  String get requestOvertime {
    return Intl.message(
      'Заявить сверхурочные',
      name: 'requestOvertime',
      desc: '',
      args: [],
    );
  }

  /// `Сверхурочные`
  String get overtimeRequests {
    return Intl.message(
      'Сверхурочные',
      name: 'overtimeRequests',
      desc: '',
      args: [],
    );
  }

  /// `Выберите дату смены и укажите фактическое начало и/или окончание. Оплата — после одобрения администратора.`
  String get overtimeRequestHint {
    return Intl.message(
      'Выберите дату смены и укажите фактическое начало и/или окончание. Оплата — после одобрения администратора.',
      name: 'overtimeRequestHint',
      desc: '',
      args: [],
    );
  }

  /// `Фактическое начало`
  String get overtimeActualStart {
    return Intl.message(
      'Фактическое начало',
      name: 'overtimeActualStart',
      desc: '',
      args: [],
    );
  }

  /// `Фактическое окончание`
  String get overtimeActualEnd {
    return Intl.message(
      'Фактическое окончание',
      name: 'overtimeActualEnd',
      desc: '',
      args: [],
    );
  }

  /// `ч`
  String get overtimeHoursUnit {
    return Intl.message('ч', name: 'overtimeHoursUnit', desc: '', args: []);
  }

  /// `+{p0} ч`
  String overtimePlusHours(Object p0) {
    return Intl.message(
      '+$p0 ч',
      name: 'overtimePlusHours',
      desc: '',
      args: [p0],
    );
  }

  /// `На рассмотрение: {p0}`
  String overtimeRequestedMinutes(Object p0) {
    return Intl.message(
      'На рассмотрение: $p0',
      name: 'overtimeRequestedMinutes',
      desc: '',
      args: [p0],
    );
  }

  /// `Отправить`
  String get requestSend {
    return Intl.message('Отправить', name: 'requestSend', desc: '', args: []);
  }

  /// `Заявка на сверхурочные отправлена`
  String get overtimeRequestSent {
    return Intl.message(
      'Заявка на сверхурочные отправлена',
      name: 'overtimeRequestSent',
      desc: '',
      args: [],
    );
  }

  /// `На эту дату нет рабочей смены. Выберите день начала смены.`
  String get overtimeNoShift {
    return Intl.message(
      'На эту дату нет рабочей смены. Выберите день начала смены.',
      name: 'overtimeNoShift',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить смену. Выберите дату ещё раз.`
  String get overtimeScheduleFailed {
    return Intl.message(
      'Не удалось загрузить смену. Выберите дату ещё раз.',
      name: 'overtimeScheduleFailed',
      desc: '',
      args: [],
    );
  }

  /// `Укажите сверхчасы: от 1 минуты до 12 часов до начала или после окончания смены.`
  String get overtimeInvalidTime {
    return Intl.message(
      'Укажите сверхчасы: от 1 минуты до 12 часов до начала или после окончания смены.',
      name: 'overtimeInvalidTime',
      desc: '',
      args: [],
    );
  }

  /// `Заявки на сверхурочные доступны рабочим.`
  String get overtimeWorkerOnly {
    return Intl.message(
      'Заявки на сверхурочные доступны рабочим.',
      name: 'overtimeWorkerOnly',
      desc: '',
      args: [],
    );
  }

  /// `На эту смену уже отправлена или одобрена заявка на сверхурочные.`
  String get overtimeRequestExists {
    return Intl.message(
      'На эту смену уже отправлена или одобрена заявка на сверхурочные.',
      name: 'overtimeRequestExists',
      desc: '',
      args: [],
    );
  }

  /// `Эта заявка уже рассмотрена. Обновите список.`
  String get overtimeRequestReviewed {
    return Intl.message(
      'Эта заявка уже рассмотрена. Обновите список.',
      name: 'overtimeRequestReviewed',
      desc: '',
      args: [],
    );
  }

  /// `На этот день уже начислены сверхурочные. Проверьте начисления, чтобы не задвоить оплату.`
  String get overtimeAlreadyAssigned {
    return Intl.message(
      'На этот день уже начислены сверхурочные. Проверьте начисления, чтобы не задвоить оплату.',
      name: 'overtimeAlreadyAssigned',
      desc: '',
      args: [],
    );
  }

  /// `Решение по сверхурочным сохранено`
  String get overtimeDecisionSaved {
    return Intl.message(
      'Решение по сверхурочным сохранено',
      name: 'overtimeDecisionSaved',
      desc: '',
      args: [],
    );
  }

  /// `Заявка на сверхурочные`
  String get notificationOvertimePending {
    return Intl.message(
      'Заявка на сверхурочные',
      name: 'notificationOvertimePending',
      desc: '',
      args: [],
    );
  }

  /// `Сверхурочные одобрены`
  String get notificationOvertimeApproved {
    return Intl.message(
      'Сверхурочные одобрены',
      name: 'notificationOvertimeApproved',
      desc: '',
      args: [],
    );
  }

  /// `Заявка на сверхурочные отклонена`
  String get notificationOvertimeRejected {
    return Intl.message(
      'Заявка на сверхурочные отклонена',
      name: 'notificationOvertimeRejected',
      desc: '',
      args: [],
    );
  }

  /// `Фильтры`
  String get filtersLabel {
    return Intl.message('Фильтры', name: 'filtersLabel', desc: '', args: []);
  }

  /// `Сбросить`
  String get filtersReset {
    return Intl.message('Сбросить', name: 'filtersReset', desc: '', args: []);
  }

  /// `Мои заявки`
  String get myRequests {
    return Intl.message('Мои заявки', name: 'myRequests', desc: '', args: []);
  }

  /// `Заявки`
  String get requestsNav {
    return Intl.message('Заявки', name: 'requestsNav', desc: '', args: []);
  }

  /// `Авансы, дополнительные смены и сверхурочные: статусы и решения администратора.`
  String get myRequestsHint {
    return Intl.message(
      'Авансы, дополнительные смены и сверхурочные: статусы и решения администратора.',
      name: 'myRequestsHint',
      desc: '',
      args: [],
    );
  }

  /// `Обновить заявки`
  String get requestsRefresh {
    return Intl.message(
      'Обновить заявки',
      name: 'requestsRefresh',
      desc: '',
      args: [],
    );
  }

  /// `Нет заявок с такими фильтрами`
  String get requestsEmpty {
    return Intl.message(
      'Нет заявок с такими фильтрами',
      name: 'requestsEmpty',
      desc: '',
      args: [],
    );
  }

  /// `{p0} / {p1}`
  String pagerPage(Object p0, Object p1) {
    return Intl.message(
      '$p0 / $p1',
      name: 'pagerPage',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Всего: {p0}`
  String pagerTotal(Object p0) {
    return Intl.message('Всего: $p0', name: 'pagerTotal', desc: '', args: [p0]);
  }

  /// `Предыдущая страница`
  String get pagerPrevious {
    return Intl.message(
      'Предыдущая страница',
      name: 'pagerPrevious',
      desc: '',
      args: [],
    );
  }

  /// `Следующая страница`
  String get pagerNext {
    return Intl.message(
      'Следующая страница',
      name: 'pagerNext',
      desc: '',
      args: [],
    );
  }

  /// `Первая страница`
  String get pagerFirst {
    return Intl.message(
      'Первая страница',
      name: 'pagerFirst',
      desc: '',
      args: [],
    );
  }

  /// `Последняя страница`
  String get pagerLast {
    return Intl.message(
      'Последняя страница',
      name: 'pagerLast',
      desc: '',
      args: [],
    );
  }

  /// `Повторить`
  String get retryAction {
    return Intl.message('Повторить', name: 'retryAction', desc: '', args: []);
  }

  /// `Остановки`
  String get stopsTab {
    return Intl.message('Остановки', name: 'stopsTab', desc: '', args: []);
  }

  /// `Общий справочник: одна остановка может входить в любое число рейсов. Время прибытия задаётся в рейсе.`
  String get stopsHint {
    return Intl.message(
      'Общий справочник: одна остановка может входить в любое число рейсов. Время прибытия задаётся в рейсе.',
      name: 'stopsHint',
      desc: '',
      args: [],
    );
  }

  /// `Остановок пока нет. Добавьте первую.`
  String get stopsEmpty {
    return Intl.message(
      'Остановок пока нет. Добавьте первую.',
      name: 'stopsEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Остановки не найдены`
  String get stopsNothingFound {
    return Intl.message(
      'Остановки не найдены',
      name: 'stopsNothingFound',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить остановки`
  String get stopsLoadFailed {
    return Intl.message(
      'Не удалось загрузить остановки',
      name: 'stopsLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Название, адрес или город`
  String get stopSearchHint {
    return Intl.message(
      'Название, адрес или город',
      name: 'stopSearchHint',
      desc: '',
      args: [],
    );
  }

  /// `Выберите остановку`
  String get stopPickerTitle {
    return Intl.message(
      'Выберите остановку',
      name: 'stopPickerTitle',
      desc: '',
      args: [],
    );
  }

  /// `уже в рейсе`
  String get stopAlreadyOnTrip {
    return Intl.message(
      'уже в рейсе',
      name: 'stopAlreadyOnTrip',
      desc: '',
      args: [],
    );
  }

  /// `Новая остановка`
  String get stopAdd {
    return Intl.message('Новая остановка', name: 'stopAdd', desc: '', args: []);
  }

  /// `Остановка`
  String get stopEdit {
    return Intl.message('Остановка', name: 'stopEdit', desc: '', args: []);
  }

  /// `Название`
  String get stopName {
    return Intl.message('Название', name: 'stopName', desc: '', args: []);
  }

  /// `Адрес`
  String get stopAddress {
    return Intl.message('Адрес', name: 'stopAddress', desc: '', args: []);
  }

  /// `Город`
  String get stopCity {
    return Intl.message('Город', name: 'stopCity', desc: '', args: []);
  }

  /// `Укажите название, адрес и город (от 2 символов)`
  String get stopFieldsRequired {
    return Intl.message(
      'Укажите название, адрес и город (от 2 символов)',
      name: 'stopFieldsRequired',
      desc: '',
      args: [],
    );
  }

  /// `Используется`
  String get stopInUseSwitch {
    return Intl.message(
      'Используется',
      name: 'stopInUseSwitch',
      desc: '',
      args: [],
    );
  }

  /// `Выключенную остановку нельзя выбрать для новых рейсов и сотрудников`
  String get stopInUseSwitchHint {
    return Intl.message(
      'Выключенную остановку нельзя выбрать для новых рейсов и сотрудников',
      name: 'stopInUseSwitchHint',
      desc: '',
      args: [],
    );
  }

  /// `не используется`
  String get stopOutOfUse {
    return Intl.message(
      'не используется',
      name: 'stopOutOfUse',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудников: {p0} · постоянных рейсов: {p1}`
  String stopUsage(Object p0, Object p1) {
    return Intl.message(
      'Сотрудников: $p0 · постоянных рейсов: $p1',
      name: 'stopUsage',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Остановка сохранена`
  String get stopSaved {
    return Intl.message(
      'Остановка сохранена',
      name: 'stopSaved',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить остановку`
  String get stopSaveFailed {
    return Intl.message(
      'Не удалось сохранить остановку',
      name: 'stopSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Удалить остановку?`
  String get stopDeleteTitle {
    return Intl.message(
      'Удалить остановку?',
      name: 'stopDeleteTitle',
      desc: '',
      args: [],
    );
  }

  /// `«{p0}» будет удалена из справочника.`
  String stopDeleteConfirm(Object p0) {
    return Intl.message(
      '«$p0» будет удалена из справочника.',
      name: 'stopDeleteConfirm',
      desc: '',
      args: [p0],
    );
  }

  /// `Остановка удалена`
  String get stopDeleted {
    return Intl.message(
      'Остановка удалена',
      name: 'stopDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось удалить остановку`
  String get stopDeleteFailed {
    return Intl.message(
      'Не удалось удалить остановку',
      name: 'stopDeleteFailed',
      desc: '',
      args: [],
    );
  }

  /// `Остановка назначена сотрудникам или входит в рейсы. Выключите её вместо удаления.`
  String get stopInUse {
    return Intl.message(
      'Остановка назначена сотрудникам или входит в рейсы. Выключите её вместо удаления.',
      name: 'stopInUse',
      desc: '',
      args: [],
    );
  }

  /// `Объединить с другой`
  String get stopMerge {
    return Intl.message(
      'Объединить с другой',
      name: 'stopMerge',
      desc: '',
      args: [],
    );
  }

  /// `Объединить остановки?`
  String get stopMergeTitle {
    return Intl.message(
      'Объединить остановки?',
      name: 'stopMergeTitle',
      desc: '',
      args: [],
    );
  }

  /// `Все сотрудники и рейсы остановки «{p0}» перейдут на «{p1}», а первая будет удалена. Отменить это нельзя.`
  String stopMergeConfirm(Object p0, Object p1) {
    return Intl.message(
      'Все сотрудники и рейсы остановки «$p0» перейдут на «$p1», а первая будет удалена. Отменить это нельзя.',
      name: 'stopMergeConfirm',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Остановки объединены`
  String get stopMerged {
    return Intl.message(
      'Остановки объединены',
      name: 'stopMerged',
      desc: '',
      args: [],
    );
  }

  /// `Обе остановки входят в один рейс. Сначала уберите одну из них из этого рейса.`
  String get stopMergeConflict {
    return Intl.message(
      'Обе остановки входят в один рейс. Сначала уберите одну из них из этого рейса.',
      name: 'stopMergeConflict',
      desc: '',
      args: [],
    );
  }

  /// `Остановка выбирается из общего справочника и не зависит от места работы. Прошлые периоды сохраняются.`
  String get userStopHint {
    return Intl.message(
      'Остановка выбирается из общего справочника и не зависит от места работы. Прошлые периоды сохраняются.',
      name: 'userStopHint',
      desc: '',
      args: [],
    );
  }

  /// `Действует с`
  String get userStopFrom {
    return Intl.message(
      'Действует с',
      name: 'userStopFrom',
      desc: '',
      args: [],
    );
  }

  /// `История`
  String get userStopHistory {
    return Intl.message('История', name: 'userStopHistory', desc: '', args: []);
  }

  /// `по настоящее время`
  String get userStopOpenEnd {
    return Intl.message(
      'по настоящее время',
      name: 'userStopOpenEnd',
      desc: '',
      args: [],
    );
  }

  /// `Остановки по порядку`
  String get tripStops {
    return Intl.message(
      'Остановки по порядку',
      name: 'tripStops',
      desc: '',
      args: [],
    );
  }

  /// `Нажмите на время, чтобы изменить прибытие на точку. (+1) — следующие сутки.`
  String get tripStopsHint {
    return Intl.message(
      'Нажмите на время, чтобы изменить прибытие на точку. (+1) — следующие сутки.',
      name: 'tripStopsHint',
      desc: '',
      args: [],
    );
  }

  /// `Остановок пока нет`
  String get tripStopsEmpty {
    return Intl.message(
      'Остановок пока нет',
      name: 'tripStopsEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Добавить остановку`
  String get tripStopAdd {
    return Intl.message(
      'Добавить остановку',
      name: 'tripStopAdd',
      desc: '',
      args: [],
    );
  }

  /// `Выше`
  String get tripStopMoveUp {
    return Intl.message('Выше', name: 'tripStopMoveUp', desc: '', args: []);
  }

  /// `Ниже`
  String get tripStopMoveDown {
    return Intl.message('Ниже', name: 'tripStopMoveDown', desc: '', args: []);
  }

  /// `Убрать из рейса`
  String get tripStopRemove {
    return Intl.message(
      'Убрать из рейса',
      name: 'tripStopRemove',
      desc: '',
      args: [],
    );
  }

  /// `Время должно идти по порядку: каждая следующая точка не раньше предыдущей.`
  String get tripStopsOrderHint {
    return Intl.message(
      'Время должно идти по порядку: каждая следующая точка не раньше предыдущей.',
      name: 'tripStopsOrderHint',
      desc: '',
      args: [],
    );
  }

  /// `Изменить время остановок рейса`
  String get tripDayTimesAction {
    return Intl.message(
      'Изменить время остановок рейса',
      name: 'tripDayTimesAction',
      desc: '',
      args: [],
    );
  }

  /// `Выберите дату рейса`
  String get tripDayTimesPickDate {
    return Intl.message(
      'Выберите дату рейса',
      name: 'tripDayTimesPickDate',
      desc: '',
      args: [],
    );
  }

  /// `У этого рейса нет предстоящих дней`
  String get tripDayTimesNoDays {
    return Intl.message(
      'У этого рейса нет предстоящих дней',
      name: 'tripDayTimesNoDays',
      desc: '',
      args: [],
    );
  }

  /// `Только для рейса этого дня. После сохранения день считается изменённым вручную: он виден в списке рейсов и больше не меняется вместе с постоянным рейсом. (+1) — следующие сутки.`
  String get tripDayTimesHint {
    return Intl.message(
      'Только для рейса этого дня. После сохранения день считается изменённым вручную: он виден в списке рейсов и больше не меняется вместе с постоянным рейсом. (+1) — следующие сутки.',
      name: 'tripDayTimesHint',
      desc: '',
      args: [],
    );
  }

  /// `Время остановок на {p0} сохранено`
  String tripDayTimesSaved(Object p0) {
    return Intl.message(
      'Время остановок на $p0 сохранено',
      name: 'tripDayTimesSaved',
      desc: '',
      args: [p0],
    );
  }

  /// `Рейсы в этот день`
  String get tripDayTimesChoose {
    return Intl.message(
      'Рейсы в этот день',
      name: 'tripDayTimesChoose',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить аналитику. Попробуйте ещё раз.`
  String get overviewLoadFailed {
    return Intl.message(
      'Не удалось загрузить аналитику. Попробуйте ещё раз.',
      name: 'overviewLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Аналитика появится после обновления сервера.`
  String get overviewUnavailable {
    return Intl.message(
      'Аналитика появится после обновления сервера.',
      name: 'overviewUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Период`
  String get overviewPeriod {
    return Intl.message('Период', name: 'overviewPeriod', desc: '', args: []);
  }

  /// `Неделя`
  String get overviewPeriodWeek {
    return Intl.message(
      'Неделя',
      name: 'overviewPeriodWeek',
      desc: '',
      args: [],
    );
  }

  /// `30 дней`
  String get overviewPeriodMonth {
    return Intl.message(
      '30 дней',
      name: 'overviewPeriodMonth',
      desc: '',
      args: [],
    );
  }

  /// `Квартал`
  String get overviewPeriodQuarter {
    return Intl.message(
      'Квартал',
      name: 'overviewPeriodQuarter',
      desc: '',
      args: [],
    );
  }

  /// `На смене сегодня`
  String get overviewOnShiftToday {
    return Intl.message(
      'На смене сегодня',
      name: 'overviewOnShiftToday',
      desc: '',
      args: [],
    );
  }

  /// `из {p0} по графику`
  String overviewOfScheduled(Object p0) {
    return Intl.message(
      'из $p0 по графику',
      name: 'overviewOfScheduled',
      desc: '',
      args: [p0],
    );
  }

  /// `не вышли: {p0}`
  String overviewMissing(Object p0) {
    return Intl.message(
      'не вышли: $p0',
      name: 'overviewMissing',
      desc: '',
      args: [p0],
    );
  }

  /// `Отработано`
  String get overviewWorked {
    return Intl.message(
      'Отработано',
      name: 'overviewWorked',
      desc: '',
      args: [],
    );
  }

  /// `{p0} % плана`
  String overviewPlanShare(Object p0) {
    return Intl.message(
      '$p0 % плана',
      name: 'overviewPlanShare',
      desc: '',
      args: [p0],
    );
  }

  /// `сверхчасы {p0}`
  String overviewOvertimeHours(Object p0) {
    return Intl.message(
      'сверхчасы $p0',
      name: 'overviewOvertimeHours',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0} ч`
  String overviewHours(Object p0) {
    return Intl.message('$p0 ч', name: 'overviewHours', desc: '', args: [p0]);
  }

  /// `Начислено за {p0}`
  String overviewAccrued(Object p0) {
    return Intl.message(
      'Начислено за $p0',
      name: 'overviewAccrued',
      desc: '',
      args: [p0],
    );
  }

  /// `к выплате {p0} %`
  String overviewPayable(Object p0) {
    return Intl.message(
      'к выплате $p0 %',
      name: 'overviewPayable',
      desc: '',
      args: [p0],
    );
  }

  /// `авансы {p0} %`
  String overviewAdvances(Object p0) {
    return Intl.message(
      'авансы $p0 %',
      name: 'overviewAdvances',
      desc: '',
      args: [p0],
    );
  }

  /// `жильё {p0} %`
  String overviewHousing(Object p0) {
    return Intl.message(
      'жильё $p0 %',
      name: 'overviewHousing',
      desc: '',
      args: [p0],
    );
  }

  /// `Заявки на рассмотрении`
  String get overviewPendingRequests {
    return Intl.message(
      'Заявки на рассмотрении',
      name: 'overviewPendingRequests',
      desc: '',
      args: [],
    );
  }

  /// `дольше двух дней: {p0}`
  String overviewOlderThanTwoDays(Object p0) {
    return Intl.message(
      'дольше двух дней: $p0',
      name: 'overviewOlderThanTwoDays',
      desc: '',
      args: [p0],
    );
  }

  /// `Часы по дням`
  String get overviewHoursByDay {
    return Intl.message(
      'Часы по дням',
      name: 'overviewHoursByDay',
      desc: '',
      args: [],
    );
  }

  /// `Часы по неделям`
  String get overviewHoursByWeek {
    return Intl.message(
      'Часы по неделям',
      name: 'overviewHoursByWeek',
      desc: '',
      args: [],
    );
  }

  /// `отработано`
  String get overviewLegendWorked {
    return Intl.message(
      'отработано',
      name: 'overviewLegendWorked',
      desc: '',
      args: [],
    );
  }

  /// `по графику`
  String get overviewLegendPlanned {
    return Intl.message(
      'по графику',
      name: 'overviewLegendPlanned',
      desc: '',
      args: [],
    );
  }

  /// `сверхчасы`
  String get overviewLegendOvertime {
    return Intl.message(
      'сверхчасы',
      name: 'overviewLegendOvertime',
      desc: '',
      args: [],
    );
  }

  /// `Самый слабый день — {p0}: {p1} % плана.`
  String overviewWeakestDay(Object p0, Object p1) {
    return Intl.message(
      'Самый слабый день — $p0: $p1 % плана.',
      name: 'overviewWeakestDay',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Сотрудники сегодня`
  String get overviewStaffToday {
    return Intl.message(
      'Сотрудники сегодня',
      name: 'overviewStaffToday',
      desc: '',
      args: [],
    );
  }

  /// `На смене`
  String get overviewAtWork {
    return Intl.message('На смене', name: 'overviewAtWork', desc: '', args: []);
  }

  /// `Неявка`
  String get overviewNoShow {
    return Intl.message('Неявка', name: 'overviewNoShow', desc: '', args: []);
  }

  /// `{p0} из {p1}`
  String overviewShiftLine(Object p0, Object p1) {
    return Intl.message(
      '$p0 из $p1',
      name: 'overviewShiftLine',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Транспорт сегодня`
  String get overviewTransportToday {
    return Intl.message(
      'Транспорт сегодня',
      name: 'overviewTransportToday',
      desc: '',
      args: [],
    );
  }

  /// `Загрузка автобусов`
  String get overviewBusLoad {
    return Intl.message(
      'Загрузка автобусов',
      name: 'overviewBusLoad',
      desc: '',
      args: [],
    );
  }

  /// `Сегодня рейсов нет`
  String get overviewNoTripsToday {
    return Intl.message(
      'Сегодня рейсов нет',
      name: 'overviewNoTripsToday',
      desc: '',
      args: [],
    );
  }

  /// `Проблемы довоза: {p0}`
  String overviewTransportIssues(Object p0) {
    return Intl.message(
      'Проблемы довоза: $p0',
      name: 'overviewTransportIssues',
      desc: '',
      args: [p0],
    );
  }

  /// `Заявки по неделям`
  String get overviewRequestsByWeek {
    return Intl.message(
      'Заявки по неделям',
      name: 'overviewRequestsByWeek',
      desc: '',
      args: [],
    );
  }

  /// `недель: {p0}`
  String overviewWeeksCount(Object p0) {
    return Intl.message(
      'недель: $p0',
      name: 'overviewWeeksCount',
      desc: '',
      args: [p0],
    );
  }

  /// `Одобрено {p0} %`
  String overviewApproved(Object p0) {
    return Intl.message(
      'Одобрено $p0 %',
      name: 'overviewApproved',
      desc: '',
      args: [p0],
    );
  }

  /// `По местам работы`
  String get overviewByWorkplace {
    return Intl.message(
      'По местам работы',
      name: 'overviewByWorkplace',
      desc: '',
      args: [],
    );
  }

  /// `{p0} чел. · {p1}`
  String overviewWorkplaceLine(Object p0, Object p1) {
    return Intl.message(
      '$p0 чел. · $p1',
      name: 'overviewWorkplaceLine',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Без места работы`
  String get overviewNoWorkplace {
    return Intl.message(
      'Без места работы',
      name: 'overviewNoWorkplace',
      desc: '',
      args: [],
    );
  }

  /// `Заявки ждут решения`
  String get overviewWaitingRequests {
    return Intl.message(
      'Заявки ждут решения',
      name: 'overviewWaitingRequests',
      desc: '',
      args: [],
    );
  }

  /// `Проблемы довоза`
  String get overviewCommuteIssues {
    return Intl.message(
      'Проблемы довоза',
      name: 'overviewCommuteIssues',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудники без остановки`
  String get overviewWithoutStop {
    return Intl.message(
      'Сотрудники без остановки',
      name: 'overviewWithoutStop',
      desc: '',
      args: [],
    );
  }

  /// `не попадут в рейсы по графику`
  String get overviewWithoutStopNote {
    return Intl.message(
      'не попадут в рейсы по графику',
      name: 'overviewWithoutStopNote',
      desc: '',
      args: [],
    );
  }

  /// `Не вышли на смену сегодня`
  String get overviewNoShowsToday {
    return Intl.message(
      'Не вышли на смену сегодня',
      name: 'overviewNoShowsToday',
      desc: '',
      args: [],
    );
  }

  /// `Всё в порядке: ничего не требует внимания`
  String get overviewAllClear {
    return Intl.message(
      'Всё в порядке: ничего не требует внимания',
      name: 'overviewAllClear',
      desc: '',
      args: [],
    );
  }

  /// `Больше всего сверхчасов`
  String get overviewOvertimeTop {
    return Intl.message(
      'Больше всего сверхчасов',
      name: 'overviewOvertimeTop',
      desc: '',
      args: [],
    );
  }

  /// `Сверхчасов за период нет`
  String get overviewNoOvertime {
    return Intl.message(
      'Сверхчасов за период нет',
      name: 'overviewNoOvertime',
      desc: '',
      args: [],
    );
  }

  /// `Нет данных за период`
  String get overviewNoData {
    return Intl.message(
      'Нет данных за период',
      name: 'overviewNoData',
      desc: '',
      args: [],
    );
  }

  /// `Сейчас {p0}`
  String tripsNow(Object p0) {
    return Intl.message('Сейчас $p0', name: 'tripsNow', desc: '', args: [p0]);
  }

  /// `Разовый`
  String get tripSingleBadge {
    return Intl.message('Разовый', name: 'tripSingleBadge', desc: '', args: []);
  }

  /// `Изменён вручную`
  String get tripChangedBadge {
    return Intl.message(
      'Изменён вручную',
      name: 'tripChangedBadge',
      desc: '',
      args: [],
    );
  }

  /// `Выезд`
  String get tripColumnDeparture {
    return Intl.message(
      'Выезд',
      name: 'tripColumnDeparture',
      desc: '',
      args: [],
    );
  }

  /// `Рейс и остановки`
  String get tripColumnTrip {
    return Intl.message(
      'Рейс и остановки',
      name: 'tripColumnTrip',
      desc: '',
      args: [],
    );
  }

  /// `Место работы и смена`
  String get tripColumnPlace {
    return Intl.message(
      'Место работы и смена',
      name: 'tripColumnPlace',
      desc: '',
      args: [],
    );
  }

  /// `Дни и время выезда`
  String get tripColumnDays {
    return Intl.message(
      'Дни и время выезда',
      name: 'tripColumnDays',
      desc: '',
      args: [],
    );
  }

  /// `Смена`
  String get tripColumnShift {
    return Intl.message('Смена', name: 'tripColumnShift', desc: '', args: []);
  }

  /// `Вид рейса`
  String get tripKindFilter {
    return Intl.message(
      'Вид рейса',
      name: 'tripKindFilter',
      desc: '',
      args: [],
    );
  }

  /// `Предыдущая неделя`
  String get tripsPreviousWeek {
    return Intl.message(
      'Предыдущая неделя',
      name: 'tripsPreviousWeek',
      desc: '',
      args: [],
    );
  }

  /// `Следующая неделя`
  String get tripsNextWeek {
    return Intl.message(
      'Следующая неделя',
      name: 'tripsNextWeek',
      desc: '',
      args: [],
    );
  }

  /// `Выбрать дату`
  String get tripsPickDate {
    return Intl.message(
      'Выбрать дату',
      name: 'tripsPickDate',
      desc: '',
      args: [],
    );
  }

  /// `Выбрать {p0}`
  String datePickerChoose(Object p0) {
    return Intl.message(
      'Выбрать $p0',
      name: 'datePickerChoose',
      desc: '',
      args: [p0],
    );
  }

  /// `Выбрать`
  String get datePickerChooseNothing {
    return Intl.message(
      'Выбрать',
      name: 'datePickerChooseNothing',
      desc: '',
      args: [],
    );
  }

  /// `Выбрать месяц`
  String get datePickerPickMonth {
    return Intl.message(
      'Выбрать месяц',
      name: 'datePickerPickMonth',
      desc: '',
      args: [],
    );
  }

  /// `Выберите месяц, затем день`
  String get datePickerMonthHint {
    return Intl.message(
      'Выберите месяц, затем день',
      name: 'datePickerMonthHint',
      desc: '',
      args: [],
    );
  }

  /// `Предыдущий год`
  String get datePickerPreviousYear {
    return Intl.message(
      'Предыдущий год',
      name: 'datePickerPreviousYear',
      desc: '',
      args: [],
    );
  }

  /// `Следующий год`
  String get datePickerNextYear {
    return Intl.message(
      'Следующий год',
      name: 'datePickerNextYear',
      desc: '',
      args: [],
    );
  }

  /// `есть проблемы довоза`
  String get tripsDayHasIssues {
    return Intl.message(
      'есть проблемы довоза',
      name: 'tripsDayHasIssues',
      desc: '',
      args: [],
    );
  }

  /// `Все проблемы`
  String get transportAllIssues {
    return Intl.message(
      'Все проблемы',
      name: 'transportAllIssues',
      desc: '',
      args: [],
    );
  }

  /// `Другие действия`
  String get transportMoreActions {
    return Intl.message(
      'Другие действия',
      name: 'transportMoreActions',
      desc: '',
      args: [],
    );
  }

  /// `Календарь рейсов`
  String get tripCalendarAction {
    return Intl.message(
      'Календарь рейсов',
      name: 'tripCalendarAction',
      desc: '',
      args: [],
    );
  }

  /// `рейса нет`
  String get tripCalendarNoTrip {
    return Intl.message(
      'рейса нет',
      name: 'tripCalendarNoTrip',
      desc: '',
      args: [],
    );
  }

  /// `Где используется`
  String get stopColumnUsage {
    return Intl.message(
      'Где используется',
      name: 'stopColumnUsage',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить рейсы. Попробуйте ещё раз.`
  String get tripsLoadFailed {
    return Intl.message(
      'Не удалось загрузить рейсы. Попробуйте ещё раз.',
      name: 'tripsLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Разовые и изменённые`
  String get tripsSpecial {
    return Intl.message(
      'Разовые и изменённые',
      name: 'tripsSpecial',
      desc: '',
      args: [],
    );
  }

  /// `На эту дату рейсов нет`
  String get tripsDayEmpty {
    return Intl.message(
      'На эту дату рейсов нет',
      name: 'tripsDayEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Выберите другую дату или назначьте рейс.`
  String get tripsDayEmptyHint {
    return Intl.message(
      'Выберите другую дату или назначьте рейс.',
      name: 'tripsDayEmptyHint',
      desc: '',
      args: [],
    );
  }

  /// `Дни постоянных рейсов после {p0} создаются, когда их открывают в календаре постоянного рейса. Здесь показаны рейсы, которые уже созданы.`
  String tripsBeyondHorizon(Object p0) {
    return Intl.message(
      'Дни постоянных рейсов после $p0 создаются, когда их открывают в календаре постоянного рейса. Здесь показаны рейсы, которые уже созданы.',
      name: 'tripsBeyondHorizon',
      desc: '',
      args: [p0],
    );
  }

  /// `изменён вручную`
  String get tripCalendarChanged {
    return Intl.message(
      'изменён вручную',
      name: 'tripCalendarChanged',
      desc: '',
      args: [],
    );
  }

  /// `отменён`
  String get tripCalendarCancelled {
    return Intl.message(
      'отменён',
      name: 'tripCalendarCancelled',
      desc: '',
      args: [],
    );
  }

  /// `В этом месяце нет дней, которые можно изменить`
  String get tripCalendarNoDays {
    return Intl.message(
      'В этом месяце нет дней, которые можно изменить',
      name: 'tripCalendarNoDays',
      desc: '',
      args: [],
    );
  }

  /// `Рейсов: {p0}`
  String tripCalendarTrips(Object p0) {
    return Intl.message(
      'Рейсов: $p0',
      name: 'tripCalendarTrips',
      desc: '',
      args: [p0],
    );
  }

  /// `Изменено вручную дней: {p0}`
  String tripSeriesChangedDays(Object p0) {
    return Intl.message(
      'Изменено вручную дней: $p0',
      name: 'tripSeriesChangedDays',
      desc: '',
      args: [p0],
    );
  }

  /// `Отменено дней: {p0}`
  String tripSeriesCancelledDays(Object p0) {
    return Intl.message(
      'Отменено дней: $p0',
      name: 'tripSeriesCancelledDays',
      desc: '',
      args: [p0],
    );
  }

  /// `Настройки постоянного рейса`
  String get tripSeriesSettings {
    return Intl.message(
      'Настройки постоянного рейса',
      name: 'tripSeriesSettings',
      desc: '',
      args: [],
    );
  }

  /// `Проверьте остановки: каждая один раз, время по порядку, остановка должна использоваться.`
  String get tripStopsInvalid {
    return Intl.message(
      'Проверьте остановки: каждая один раз, время по порядку, остановка должна использоваться.',
      name: 'tripStopsInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Место работы`
  String get tripWorkplacePoint {
    return Intl.message(
      'Место работы',
      name: 'tripWorkplacePoint',
      desc: '',
      args: [],
    );
  }

  /// `конечная точка`
  String get tripWorkplaceLast {
    return Intl.message(
      'конечная точка',
      name: 'tripWorkplaceLast',
      desc: '',
      args: [],
    );
  }

  /// `начальная точка`
  String get tripWorkplaceFirst {
    return Intl.message(
      'начальная точка',
      name: 'tripWorkplaceFirst',
      desc: '',
      args: [],
    );
  }

  /// `Адрес не заполнен`
  String get tripWorkplaceAddressMissing {
    return Intl.message(
      'Адрес не заполнен',
      name: 'tripWorkplaceAddressMissing',
      desc: '',
      args: [],
    );
  }

  /// `Заполните адрес и город места работы перед сохранением рейса.`
  String get tripWorkplaceAddressRequired {
    return Intl.message(
      'Заполните адрес и город места работы перед сохранением рейса.',
      name: 'tripWorkplaceAddressRequired',
      desc: '',
      args: [],
    );
  }

  /// `Место работы — последняя точка по пути на работу и первая по пути с работы.`
  String get tripWorkplaceOffsetInvalid {
    return Intl.message(
      'Место работы — последняя точка по пути на работу и первая по пути с работы.',
      name: 'tripWorkplaceOffsetInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Прибытие на работу`
  String get tripWorkplaceArrival {
    return Intl.message(
      'Прибытие на работу',
      name: 'tripWorkplaceArrival',
      desc: '',
      args: [],
    );
  }

  /// `Выезд с работы`
  String get tripWorkplaceDeparture {
    return Intl.message(
      'Выезд с работы',
      name: 'tripWorkplaceDeparture',
      desc: '',
      args: [],
    );
  }

  /// `Название рейса`
  String get tripName {
    return Intl.message('Название рейса', name: 'tripName', desc: '', args: []);
  }

  /// `Например: Плзень → Завод`
  String get tripNameHint {
    return Intl.message(
      'Например: Плзень → Завод',
      name: 'tripNameHint',
      desc: '',
      args: [],
    );
  }

  /// `Введите название`
  String get tripNameRequired {
    return Intl.message(
      'Введите название',
      name: 'tripNameRequired',
      desc: '',
      args: [],
    );
  }

  /// `Место работы`
  String get tripWorkplace {
    return Intl.message(
      'Место работы',
      name: 'tripWorkplace',
      desc: '',
      args: [],
    );
  }

  /// `Название или город`
  String get tripWorkplaceSearch {
    return Intl.message(
      'Название или город',
      name: 'tripWorkplaceSearch',
      desc: '',
      args: [],
    );
  }

  /// `Выберите место работы`
  String get tripWorkplaceRequired {
    return Intl.message(
      'Выберите место работы',
      name: 'tripWorkplaceRequired',
      desc: '',
      args: [],
    );
  }

  /// `Из маршрута: назначьте водителя и автобус`
  String get tripSeriesDraft {
    return Intl.message(
      'Из маршрута: назначьте водителя и автобус',
      name: 'tripSeriesDraft',
      desc: '',
      args: [],
    );
  }

  /// `Пассажиров нет`
  String get tripPassengersNone {
    return Intl.message(
      'Пассажиров нет',
      name: 'tripPassengersNone',
      desc: '',
      args: [],
    );
  }

  /// `Состав начатого или отменённого рейса изменить нельзя.`
  String get tripPassengersFinal {
    return Intl.message(
      'Состав начатого или отменённого рейса изменить нельзя.',
      name: 'tripPassengersFinal',
      desc: '',
      args: [],
    );
  }

  /// `Добавить пассажира`
  String get tripPassengerAdd {
    return Intl.message(
      'Добавить пассажира',
      name: 'tripPassengerAdd',
      desc: '',
      args: [],
    );
  }

  /// `Убрать из рейса`
  String get tripPassengerRemove {
    return Intl.message(
      'Убрать из рейса',
      name: 'tripPassengerRemove',
      desc: '',
      args: [],
    );
  }

  /// `добавлен вручную`
  String get tripPassengerManual {
    return Intl.message(
      'добавлен вручную',
      name: 'tripPassengerManual',
      desc: '',
      args: [],
    );
  }

  /// `остановка «{p0}» не входит в рейс`
  String tripPassengerStopElsewhere(Object p0) {
    return Intl.message(
      'остановка «$p0» не входит в рейс',
      name: 'tripPassengerStopElsewhere',
      desc: '',
      args: [p0],
    );
  }

  /// `По дням недели`
  String get tripModeWeekdays {
    return Intl.message(
      'По дням недели',
      name: 'tripModeWeekdays',
      desc: '',
      args: [],
    );
  }

  /// `По графику сотрудников`
  String get tripModeSchedule {
    return Intl.message(
      'По графику сотрудников',
      name: 'tripModeSchedule',
      desc: '',
      args: [],
    );
  }

  /// `Довоз по графику`
  String get tripPlanNew {
    return Intl.message(
      'Довоз по графику',
      name: 'tripPlanNew',
      desc: '',
      args: [],
    );
  }

  /// `Изменить довоз по графику`
  String get tripPlanEdit {
    return Intl.message(
      'Изменить довоз по графику',
      name: 'tripPlanEdit',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы создаются на те дни, когда выбранные сотрудники работают смену.`
  String get tripPlanHint {
    return Intl.message(
      'Рейсы создаются на те дни, когда выбранные сотрудники работают смену.',
      name: 'tripPlanHint',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудники`
  String get tripPlanPeople {
    return Intl.message(
      'Сотрудники',
      name: 'tripPlanPeople',
      desc: '',
      args: [],
    );
  }

  /// `Группа — сотрудники с общим графиком. Выберите группу целиком или отметьте отдельных людей.`
  String get tripPlanPeopleHint {
    return Intl.message(
      'Группа — сотрудники с общим графиком. Выберите группу целиком или отметьте отдельных людей.',
      name: 'tripPlanPeopleHint',
      desc: '',
      args: [],
    );
  }

  /// `Имя, логин или место работы`
  String get tripPlanSearch {
    return Intl.message(
      'Имя, логин или место работы',
      name: 'tripPlanSearch',
      desc: '',
      args: [],
    );
  }

  /// `Графики на дату`
  String get tripPlanGroupsDate {
    return Intl.message(
      'Графики на дату',
      name: 'tripPlanGroupsDate',
      desc: '',
      args: [],
    );
  }

  /// `{p0} чел.`
  String tripPlanGroupCount(Object p0) {
    return Intl.message(
      '$p0 чел.',
      name: 'tripPlanGroupCount',
      desc: '',
      args: [p0],
    );
  }

  /// `сейчас: {p0}`
  String tripPlanGroupStage(Object p0) {
    return Intl.message(
      'сейчас: $p0',
      name: 'tripPlanGroupStage',
      desc: '',
      args: [p0],
    );
  }

  /// `Без цикла смен`
  String get tripPlanNoCycle {
    return Intl.message(
      'Без цикла смен',
      name: 'tripPlanNoCycle',
      desc: '',
      args: [],
    );
  }

  /// `выбрано: {p0}`
  String tripPlanSelected(Object p0) {
    return Intl.message(
      'выбрано: $p0',
      name: 'tripPlanSelected',
      desc: '',
      args: [p0],
    );
  }

  /// `Сотрудники не найдены`
  String get tripPlanNoGroups {
    return Intl.message(
      'Сотрудники не найдены',
      name: 'tripPlanNoGroups',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить графики`
  String get tripPlanGroupsFailed {
    return Intl.message(
      'Не удалось загрузить графики',
      name: 'tripPlanGroupsFailed',
      desc: '',
      args: [],
    );
  }

  /// `нет остановки`
  String get tripPlanNoStop {
    return Intl.message(
      'нет остановки',
      name: 'tripPlanNoStop',
      desc: '',
      args: [],
    );
  }

  /// `Без остановки: {p0}.`
  String tripPlanWithoutStop(Object p0) {
    return Intl.message(
      'Без остановки: $p0.',
      name: 'tripPlanWithoutStop',
      desc: '',
      args: [p0],
    );
  }

  /// `Смены`
  String get tripPlanShifts {
    return Intl.message('Смены', name: 'tripPlanShifts', desc: '', args: []);
  }

  /// `Для каждой смены настройте поездку на работу и с работы.`
  String get tripPlanShiftsHint {
    return Intl.message(
      'Для каждой смены настройте поездку на работу и с работы.',
      name: 'tripPlanShiftsHint',
      desc: '',
      args: [],
    );
  }

  /// `Выберите сотрудников — появятся смены их графика.`
  String get tripPlanChoosePeopleFirst {
    return Intl.message(
      'Выберите сотрудников — появятся смены их графика.',
      name: 'tripPlanChoosePeopleFirst',
      desc: '',
      args: [],
    );
  }

  /// `Добавить смену`
  String get tripPlanAddShift {
    return Intl.message(
      'Добавить смену',
      name: 'tripPlanAddShift',
      desc: '',
      args: [],
    );
  }

  /// `День выезда`
  String get tripPlanDepartureDay {
    return Intl.message(
      'День выезда',
      name: 'tripPlanDepartureDay',
      desc: '',
      args: [],
    );
  }

  /// `накануне смены`
  String get tripPlanDayBefore {
    return Intl.message(
      'накануне смены',
      name: 'tripPlanDayBefore',
      desc: '',
      args: [],
    );
  }

  /// `в день начала смены`
  String get tripPlanDaySame {
    return Intl.message(
      'в день начала смены',
      name: 'tripPlanDaySame',
      desc: '',
      args: [],
    );
  }

  /// `на следующий день`
  String get tripPlanDayNext {
    return Intl.message(
      'на следующий день',
      name: 'tripPlanDayNext',
      desc: '',
      args: [],
    );
  }

  /// `через день`
  String get tripPlanDayAfterNext {
    return Intl.message(
      'через день',
      name: 'tripPlanDayAfterNext',
      desc: '',
      args: [],
    );
  }

  /// `Прибытие на работу {p0} · смена с {p1}`
  String tripPlanArrival(Object p0, Object p1) {
    return Intl.message(
      'Прибытие на работу $p0 · смена с $p1',
      name: 'tripPlanArrival',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Выезд с работы {p0} · смена до {p1}`
  String tripPlanLeaving(Object p0, Object p1) {
    return Intl.message(
      'Выезд с работы $p0 · смена до $p1',
      name: 'tripPlanLeaving',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Довоз не подходит ко времени смены`
  String get tripPlanTimeMismatch {
    return Intl.message(
      'Довоз не подходит ко времени смены',
      name: 'tripPlanTimeMismatch',
      desc: '',
      args: [],
    );
  }

  /// `Взять остановки обратного направления`
  String get tripPlanCopyReversed {
    return Intl.message(
      'Взять остановки обратного направления',
      name: 'tripPlanCopyReversed',
      desc: '',
      args: [],
    );
  }

  /// `Остановки сотрудников не входят в рейс: {p0}`
  String tripPlanMissingStops(Object p0) {
    return Intl.message(
      'Остановки сотрудников не входят в рейс: $p0',
      name: 'tripPlanMissingStops',
      desc: '',
      args: [p0],
    );
  }

  /// `Выберите хотя бы одного сотрудника`
  String get tripPlanMembersRequired {
    return Intl.message(
      'Выберите хотя бы одного сотрудника',
      name: 'tripPlanMembersRequired',
      desc: '',
      args: [],
    );
  }

  /// `Включите хотя бы одну поездку`
  String get tripPlanLegsRequired {
    return Intl.message(
      'Включите хотя бы одну поездку',
      name: 'tripPlanLegsRequired',
      desc: '',
      args: [],
    );
  }

  /// `Выберите водителя и автобус для каждой включённой поездки`
  String get tripPlanLegIncomplete {
    return Intl.message(
      'Выберите водителя и автобус для каждой включённой поездки',
      name: 'tripPlanLegIncomplete',
      desc: '',
      args: [],
    );
  }

  /// `Довоз сохранён`
  String get tripPlanSaved {
    return Intl.message(
      'Довоз сохранён',
      name: 'tripPlanSaved',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить довоз`
  String get tripPlanSaveFailed {
    return Intl.message(
      'Не удалось сохранить довоз',
      name: 'tripPlanSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Довоз удалён`
  String get tripPlanDeleted {
    return Intl.message(
      'Довоз удалён',
      name: 'tripPlanDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Удалить довоз?`
  String get tripPlanDeleteTitle {
    return Intl.message(
      'Удалить довоз?',
      name: 'tripPlanDeleteTitle',
      desc: '',
      args: [],
    );
  }

  /// `«{p0}»: будущие рейсы будут удалены, уже выполненные останутся.`
  String tripPlanDeleteConfirm(Object p0) {
    return Intl.message(
      '«$p0»: будущие рейсы будут удалены, уже выполненные останутся.',
      name: 'tripPlanDeleteConfirm',
      desc: '',
      args: [p0],
    );
  }

  /// `Довоз уже удалён`
  String get tripPlanNotFound {
    return Intl.message(
      'Довоз уже удалён',
      name: 'tripPlanNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Водитель уже занят в другом рейсе в это время`
  String get tripDriverBusy {
    return Intl.message(
      'Водитель уже занят в другом рейсе в это время',
      name: 'tripDriverBusy',
      desc: '',
      args: [],
    );
  }

  /// `Автобус уже занят в другом рейсе в это время`
  String get tripVehicleBusy {
    return Intl.message(
      'Автобус уже занят в другом рейсе в это время',
      name: 'tripVehicleBusy',
      desc: '',
      args: [],
    );
  }

  /// `Остановка не найдена или не используется`
  String get stopUnavailable {
    return Intl.message(
      'Остановка не найдена или не используется',
      name: 'stopUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Остановку можно назначить только рабочему`
  String get stopWorkerOnly {
    return Intl.message(
      'Остановку можно назначить только рабочему',
      name: 'stopWorkerOnly',
      desc: '',
      args: [],
    );
  }

  /// `Пассажиром может быть только активный рабочий`
  String get tripPassengerInvalid {
    return Intl.message(
      'Пассажиром может быть только активный рабочий',
      name: 'tripPassengerInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Этого человека уже нет в рейсе`
  String get tripPassengerNotFound {
    return Intl.message(
      'Этого человека уже нет в рейсе',
      name: 'tripPassengerNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Довоз назначается только активным рабочим. Проверьте выбранных сотрудников.`
  String get tripPlanMembersInvalid {
    return Intl.message(
      'Довоз назначается только активным рабочим. Проверьте выбранных сотрудников.',
      name: 'tripPlanMembersInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Уже в другом довозе для той же смены: {p0}`
  String tripPlanMemberConflict(Object p0) {
    return Intl.message(
      'Уже в другом довозе для той же смены: $p0',
      name: 'tripPlanMemberConflict',
      desc: '',
      args: [p0],
    );
  }

  /// `сотрудников: {p0}`
  String tripPlanMembers(Object p0) {
    return Intl.message(
      'сотрудников: $p0',
      name: 'tripPlanMembers',
      desc: '',
      args: [p0],
    );
  }

  /// `отпуск до {p0}`
  String scheduleExceptionVacation(Object p0) {
    return Intl.message(
      'отпуск до $p0',
      name: 'scheduleExceptionVacation',
      desc: '',
      args: [p0],
    );
  }

  /// `больничный до {p0}`
  String scheduleExceptionSick(Object p0) {
    return Intl.message(
      'больничный до $p0',
      name: 'scheduleExceptionSick',
      desc: '',
      args: [p0],
    );
  }

  /// `уволен`
  String get scheduleExceptionDismissal {
    return Intl.message(
      'уволен',
      name: 'scheduleExceptionDismissal',
      desc: '',
      args: [],
    );
  }

  /// `неявка`
  String get scheduleExceptionNoShow {
    return Intl.message(
      'неявка',
      name: 'scheduleExceptionNoShow',
      desc: '',
      args: [],
    );
  }

  /// `день изменён`
  String get scheduleExceptionDayChanged {
    return Intl.message(
      'день изменён',
      name: 'scheduleExceptionDayChanged',
      desc: '',
      args: [],
    );
  }

  /// `доп. смена`
  String get scheduleExceptionExtra {
    return Intl.message(
      'доп. смена',
      name: 'scheduleExceptionExtra',
      desc: '',
      args: [],
    );
  }

  /// `сверхчасы`
  String get scheduleExceptionOvertime {
    return Intl.message(
      'сверхчасы',
      name: 'scheduleExceptionOvertime',
      desc: '',
      args: [],
    );
  }

  /// `не работает`
  String get scheduleExceptionAway {
    return Intl.message(
      'не работает',
      name: 'scheduleExceptionAway',
      desc: '',
      args: [],
    );
  }

  /// `Требует внимания`
  String get transportIssuesTitle {
    return Intl.message(
      'Требует внимания',
      name: 'transportIssuesTitle',
      desc: '',
      args: [],
    );
  }

  /// `Требует внимания: {p0}`
  String transportIssuesCount(Object p0) {
    return Intl.message(
      'Требует внимания: $p0',
      name: 'transportIssuesCount',
      desc: '',
      args: [p0],
    );
  }

  /// `Проблем нет`
  String get transportIssuesEmpty {
    return Intl.message(
      'Проблем нет',
      name: 'transportIssuesEmpty',
      desc: '',
      args: [],
    );
  }

  /// `{p0}: не назначена остановка`
  String issueNoStop(Object p0) {
    return Intl.message(
      '$p0: не назначена остановка',
      name: 'issueNoStop',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0}: остановка «{p1}» не входит в рейс`
  String issueStopNotInTrip(Object p0, Object p1) {
    return Intl.message(
      '$p0: остановка «$p1» не входит в рейс',
      name: 'issueStopNotInTrip',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Пассажиров {p0}, мест {p1}`
  String issueOverCapacity(Object p0, Object p1) {
    return Intl.message(
      'Пассажиров $p0, мест $p1',
      name: 'issueOverCapacity',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Водитель занят в другом рейсе: {p0}`
  String issueCrewConflictDriver(Object p0) {
    return Intl.message(
      'Водитель занят в другом рейсе: $p0',
      name: 'issueCrewConflictDriver',
      desc: '',
      args: [p0],
    );
  }

  /// `Автобус занят в другом рейсе: {p0}`
  String issueCrewConflictVehicle(Object p0) {
    return Intl.message(
      'Автобус занят в другом рейсе: $p0',
      name: 'issueCrewConflictVehicle',
      desc: '',
      args: [p0],
    );
  }

  /// `Рейс не создан: водитель или автобус выезжает в это же время`
  String get issueTripNotCreated {
    return Intl.message(
      'Рейс не создан: водитель или автобус выезжает в это же время',
      name: 'issueTripNotCreated',
      desc: '',
      args: [],
    );
  }

  /// `Не подходит к смене: прибытие на работу {p0}, смена с {p1}`
  String issueTimeMismatchIn(Object p0, Object p1) {
    return Intl.message(
      'Не подходит к смене: прибытие на работу $p0, смена с $p1',
      name: 'issueTimeMismatchIn',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Не подходит к смене: выезд с работы {p0}, смена до {p1}`
  String issueTimeMismatchOut(Object p0, Object p1) {
    return Intl.message(
      'Не подходит к смене: выезд с работы $p0, смена до $p1',
      name: 'issueTimeMismatchOut',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `{p0}: нужен другой довоз {p1} к {p2} ({p3})`
  String issueNeedsCommute(Object p0, Object p1, Object p2, Object p3) {
    return Intl.message(
      '$p0: нужен другой довоз $p1 к $p2 ($p3)',
      name: 'issueNeedsCommute',
      desc: '',
      args: [p0, p1, p2, p3],
    );
  }

  /// `сверхчасы до смены`
  String get issueReasonOvertimeBefore {
    return Intl.message(
      'сверхчасы до смены',
      name: 'issueReasonOvertimeBefore',
      desc: '',
      args: [],
    );
  }

  /// `сверхчасы после смены`
  String get issueReasonOvertimeAfter {
    return Intl.message(
      'сверхчасы после смены',
      name: 'issueReasonOvertimeAfter',
      desc: '',
      args: [],
    );
  }

  /// `своё время смены`
  String get issueReasonIndividual {
    return Intl.message(
      'своё время смены',
      name: 'issueReasonIndividual',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы не создаются: водитель, автобус или место работы недоступны`
  String get issueTemplateNotRunning {
    return Intl.message(
      'Рейсы не создаются: водитель, автобус или место работы недоступны',
      name: 'issueTemplateNotRunning',
      desc: '',
      args: [],
    );
  }

  /// `У места работы «{p0}» не заполнен адрес`
  String issueWorkplaceAddress(Object p0) {
    return Intl.message(
      'У места работы «$p0» не заполнен адрес',
      name: 'issueWorkplaceAddress',
      desc: '',
      args: [p0],
    );
  }

  /// `Даты: {p0}`
  String issueDates(Object p0) {
    return Intl.message('Даты: $p0', name: 'issueDates', desc: '', args: [p0]);
  }

  /// `Посадить на рейс {p0}`
  String issueSeatOnTrip(Object p0) {
    return Intl.message(
      'Посадить на рейс $p0',
      name: 'issueSeatOnTrip',
      desc: '',
      args: [p0],
    );
  }

  /// `Создать рейс`
  String get issueCreateTrip {
    return Intl.message(
      'Создать рейс',
      name: 'issueCreateTrip',
      desc: '',
      args: [],
    );
  }

  /// `Назначить остановку`
  String get issueAssignStop {
    return Intl.message(
      'Назначить остановку',
      name: 'issueAssignStop',
      desc: '',
      args: [],
    );
  }

  /// `Пассажир добавлен в рейс`
  String get issuePassengerAdded {
    return Intl.message(
      'Пассажир добавлен в рейс',
      name: 'issuePassengerAdded',
      desc: '',
      args: [],
    );
  }

  /// `Посадка: {p0}`
  String driverStopBoarding(Object p0) {
    return Intl.message(
      'Посадка: $p0',
      name: 'driverStopBoarding',
      desc: '',
      args: [p0],
    );
  }

  /// `Высадка: {p0}`
  String driverStopAlighting(Object p0) {
    return Intl.message(
      'Высадка: $p0',
      name: 'driverStopAlighting',
      desc: '',
      args: [p0],
    );
  }

  /// `Ваша остановка не входит в этот рейс — уточните у администратора`
  String get commuteNoStopOnTrip {
    return Intl.message(
      'Ваша остановка не входит в этот рейс — уточните у администратора',
      name: 'commuteNoStopOnTrip',
      desc: '',
      args: [],
    );
  }

  /// `Ожидают`
  String get requestsTabWaiting {
    return Intl.message(
      'Ожидают',
      name: 'requestsTabWaiting',
      desc: '',
      args: [],
    );
  }

  /// `Рассмотренные`
  String get requestsTabReviewed {
    return Intl.message(
      'Рассмотренные',
      name: 'requestsTabReviewed',
      desc: '',
      args: [],
    );
  }

  /// `Заявок пока нет`
  String get requestsNone {
    return Intl.message(
      'Заявок пока нет',
      name: 'requestsNone',
      desc: '',
      args: [],
    );
  }

  /// `Рассмотренные заявки`
  String get requestsReviewed {
    return Intl.message(
      'Рассмотренные заявки',
      name: 'requestsReviewed',
      desc: '',
      args: [],
    );
  }

  /// `На рассмотрении`
  String get requestStatusPending {
    return Intl.message(
      'На рассмотрении',
      name: 'requestStatusPending',
      desc: '',
      args: [],
    );
  }

  /// `Одобрено`
  String get requestStatusApproved {
    return Intl.message(
      'Одобрено',
      name: 'requestStatusApproved',
      desc: '',
      args: [],
    );
  }

  /// `Отклонено`
  String get requestStatusRejected {
    return Intl.message(
      'Отклонено',
      name: 'requestStatusRejected',
      desc: '',
      args: [],
    );
  }

  /// `Причина отказа`
  String get requestRejectionReason {
    return Intl.message(
      'Причина отказа',
      name: 'requestRejectionReason',
      desc: '',
      args: [],
    );
  }

  /// `Комментарий администратора`
  String get requestReviewComment {
    return Intl.message(
      'Комментарий администратора',
      name: 'requestReviewComment',
      desc: '',
      args: [],
    );
  }

  /// `Отправлено: {p0}`
  String requestCreatedOn(Object p0) {
    return Intl.message(
      'Отправлено: $p0',
      name: 'requestCreatedOn',
      desc: '',
      args: [p0],
    );
  }

  /// `Рассмотрено: {p0}`
  String requestReviewedOn(Object p0) {
    return Intl.message(
      'Рассмотрено: $p0',
      name: 'requestReviewedOn',
      desc: '',
      args: [p0],
    );
  }

  /// `Дата смены: {p0}`
  String requestShiftDate(Object p0) {
    return Intl.message(
      'Дата смены: $p0',
      name: 'requestShiftDate',
      desc: '',
      args: [p0],
    );
  }

  /// `Отклонить заявку?`
  String get requestRejectTitle {
    return Intl.message(
      'Отклонить заявку?',
      name: 'requestRejectTitle',
      desc: '',
      args: [],
    );
  }

  /// `Комментарий (необязательно)`
  String get requestOptionalComment {
    return Intl.message(
      'Комментарий (необязательно)',
      name: 'requestOptionalComment',
      desc: '',
      args: [],
    );
  }

  /// `Объясните причину отказа — пользователь увидит её в своей заявке.`
  String get requestRejectionHint {
    return Intl.message(
      'Объясните причину отказа — пользователь увидит её в своей заявке.',
      name: 'requestRejectionHint',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить решение. Попробуйте ещё раз.`
  String get requestReviewFailed {
    return Intl.message(
      'Не удалось сохранить решение. Попробуйте ещё раз.',
      name: 'requestReviewFailed',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось обновить заявки. Попробуйте ещё раз.`
  String get requestsLoadFailed {
    return Intl.message(
      'Не удалось обновить заявки. Попробуйте ещё раз.',
      name: 'requestsLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Отсутствие / увольнение`
  String get rotationInterruption {
    return Intl.message(
      'Отсутствие / увольнение',
      name: 'rotationInterruption',
      desc: '',
      args: [],
    );
  }

  /// `Отпуск`
  String get rotationVacation {
    return Intl.message('Отпуск', name: 'rotationVacation', desc: '', args: []);
  }

  /// `Увольнение`
  String get rotationDismissal {
    return Intl.message(
      'Увольнение',
      name: 'rotationDismissal',
      desc: '',
      args: [],
    );
  }

  /// `Не работает с: {p0}`
  String rotationNotWorkingFrom(Object p0) {
    return Intl.message(
      'Не работает с: $p0',
      name: 'rotationNotWorkingFrom',
      desc: '',
      args: [p0],
    );
  }

  /// `Последний день отпуска: {p0}`
  String rotationVacationThrough(Object p0) {
    return Intl.message(
      'Последний день отпуска: $p0',
      name: 'rotationVacationThrough',
      desc: '',
      args: [p0],
    );
  }

  /// `Весь период — без смен. После последнего дня отпуска начнётся следующая смена по циклу, а не прежняя.`
  String get rotationVacationHint {
    return Intl.message(
      'Весь период — без смен. После последнего дня отпуска начнётся следующая смена по циклу, а не прежняя.',
      name: 'rotationVacationHint',
      desc: '',
      args: [],
    );
  }

  /// `С этой даты график останавливается. Аккаунт остаётся доступным. Для другой работы измените место работы в карточке сотрудника и назначьте новый цикл.`
  String get rotationDismissalHint {
    return Intl.message(
      'С этой даты график останавливается. Аккаунт остаётся доступным. Для другой работы измените место работы в карточке сотрудника и назначьте новый цикл.',
      name: 'rotationDismissalHint',
      desc: '',
      args: [],
    );
  }

  /// `История циклов и мест работы`
  String get rotationHistory {
    return Intl.message(
      'История циклов и мест работы',
      name: 'rotationHistory',
      desc: '',
      args: [],
    );
  }

  /// `С {p0} до {p1} (не включая)`
  String rotationPeriod(Object p0, Object p1) {
    return Intl.message(
      'С $p0 до $p1 (не включая)',
      name: 'rotationPeriod',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Действует с {p0}`
  String rotationOpenFrom(Object p0) {
    return Intl.message(
      'Действует с $p0',
      name: 'rotationOpenFrom',
      desc: '',
      args: [p0],
    );
  }

  /// `Возобновление: {p0}`
  String rotationResumes(Object p0) {
    return Intl.message(
      'Возобновление: $p0',
      name: 'rotationResumes',
      desc: '',
      args: [p0],
    );
  }

  /// `Сначала назначьте работнику цикл смен.`
  String get rotationNotFound {
    return Intl.message(
      'Сначала назначьте работнику цикл смен.',
      name: 'rotationNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Проверьте даты: перерыв не может начаться до цикла, а конец отпуска — раньше начала.`
  String get rotationPauseInvalid {
    return Intl.message(
      'Проверьте даты: перерыв не может начаться до цикла, а конец отпуска — раньше начала.',
      name: 'rotationPauseInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Цикл уже остановлен. Назначьте новый цикл, чтобы возобновить работу.`
  String get rotationAlreadyStopped {
    return Intl.message(
      'Цикл уже остановлен. Назначьте новый цикл, чтобы возобновить работу.',
      name: 'rotationAlreadyStopped',
      desc: '',
      args: [],
    );
  }

  /// `Уведомления`
  String get notificationsTitle {
    return Intl.message(
      'Уведомления',
      name: 'notificationsTitle',
      desc: '',
      args: [],
    );
  }

  /// `Пока нет уведомлений`
  String get notificationsEmpty {
    return Intl.message(
      'Пока нет уведомлений',
      name: 'notificationsEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Здесь появятся изменения графика, довоза и статусы заявок.`
  String get notificationsEmptyHint {
    return Intl.message(
      'Здесь появятся изменения графика, довоза и статусы заявок.',
      name: 'notificationsEmptyHint',
      desc: '',
      args: [],
    );
  }

  /// `Прочитать все`
  String get notificationsReadAll {
    return Intl.message(
      'Прочитать все',
      name: 'notificationsReadAll',
      desc: '',
      args: [],
    );
  }

  /// `Очистить список`
  String get notificationsClearAll {
    return Intl.message(
      'Очистить список',
      name: 'notificationsClearAll',
      desc: '',
      args: [],
    );
  }

  /// `Удалить все текущие уведомления этого аккаунта, включая прочитанные? Восстановить их нельзя. Новые уведомления продолжат приходить.`
  String get notificationsClearConfirm {
    return Intl.message(
      'Удалить все текущие уведомления этого аккаунта, включая прочитанные? Восстановить их нельзя. Новые уведомления продолжат приходить.',
      name: 'notificationsClearConfirm',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось очистить уведомления. Список сохранён — попробуйте ещё раз.`
  String get notificationsClearFailed {
    return Intl.message(
      'Не удалось очистить уведомления. Список сохранён — попробуйте ещё раз.',
      name: 'notificationsClearFailed',
      desc: '',
      args: [],
    );
  }

  /// `Показать ещё`
  String get notificationsMore {
    return Intl.message(
      'Показать ещё',
      name: 'notificationsMore',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось обновить уведомления. Попробуйте ещё раз.`
  String get notificationsFailed {
    return Intl.message(
      'Не удалось обновить уведомления. Попробуйте ещё раз.',
      name: 'notificationsFailed',
      desc: '',
      args: [],
    );
  }

  /// `Включить уведомления устройства`
  String get notificationsEnable {
    return Intl.message(
      'Включить уведомления устройства',
      name: 'notificationsEnable',
      desc: '',
      args: [],
    );
  }

  /// `Уведомления запрещены в настройках устройства или браузера. История в приложении остаётся доступной.`
  String get notificationsPermission {
    return Intl.message(
      'Уведомления запрещены в настройках устройства или браузера. История в приложении остаётся доступной.',
      name: 'notificationsPermission',
      desc: '',
      args: [],
    );
  }

  /// `Уведомления устройства включены`
  String get notificationsEnabled {
    return Intl.message(
      'Уведомления устройства включены',
      name: 'notificationsEnabled',
      desc: '',
      args: [],
    );
  }

  /// `Непрочитанное`
  String get notificationsUnread {
    return Intl.message(
      'Непрочитанное',
      name: 'notificationsUnread',
      desc: '',
      args: [],
    );
  }

  /// `Откройте BC, чтобы посмотреть изменения.`
  String get notificationBody {
    return Intl.message(
      'Откройте BC, чтобы посмотреть изменения.',
      name: 'notificationBody',
      desc: '',
      args: [],
    );
  }

  /// `Новая заявка на аванс`
  String get notificationAdvancePending {
    return Intl.message(
      'Новая заявка на аванс',
      name: 'notificationAdvancePending',
      desc: '',
      args: [],
    );
  }

  /// `Аванс одобрен`
  String get notificationAdvanceApproved {
    return Intl.message(
      'Аванс одобрен',
      name: 'notificationAdvanceApproved',
      desc: '',
      args: [],
    );
  }

  /// `Заявка на аванс отклонена`
  String get notificationAdvanceRejected {
    return Intl.message(
      'Заявка на аванс отклонена',
      name: 'notificationAdvanceRejected',
      desc: '',
      args: [],
    );
  }

  /// `Новая заявка на дополнительную смену`
  String get notificationExtraPending {
    return Intl.message(
      'Новая заявка на дополнительную смену',
      name: 'notificationExtraPending',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительная смена одобрена`
  String get notificationExtraApproved {
    return Intl.message(
      'Дополнительная смена одобрена',
      name: 'notificationExtraApproved',
      desc: '',
      args: [],
    );
  }

  /// `Заявка на дополнительную смену отклонена`
  String get notificationExtraRejected {
    return Intl.message(
      'Заявка на дополнительную смену отклонена',
      name: 'notificationExtraRejected',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительная смена отменена`
  String get notificationExtraCancelled {
    return Intl.message(
      'Дополнительная смена отменена',
      name: 'notificationExtraCancelled',
      desc: '',
      args: [],
    );
  }

  /// `График смен обновлён`
  String get notificationSchedule {
    return Intl.message(
      'График смен обновлён',
      name: 'notificationSchedule',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительные часы обновлены`
  String get notificationOvertime {
    return Intl.message(
      'Дополнительные часы обновлены',
      name: 'notificationOvertime',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительные часы отменены`
  String get notificationOvertimeCancelled {
    return Intl.message(
      'Дополнительные часы отменены',
      name: 'notificationOvertimeCancelled',
      desc: '',
      args: [],
    );
  }

  /// `Довоз обновлён`
  String get notificationTransport {
    return Intl.message(
      'Довоз обновлён',
      name: 'notificationTransport',
      desc: '',
      args: [],
    );
  }

  /// `Рейс отменён`
  String get notificationTripCancelled {
    return Intl.message(
      'Рейс отменён',
      name: 'notificationTripCancelled',
      desc: '',
      args: [],
    );
  }

  /// `Рейс начался`
  String get notificationTripStarted {
    return Intl.message(
      'Рейс начался',
      name: 'notificationTripStarted',
      desc: '',
      args: [],
    );
  }

  /// `Рейс завершён`
  String get notificationTripCompleted {
    return Intl.message(
      'Рейс завершён',
      name: 'notificationTripCompleted',
      desc: '',
      args: [],
    );
  }

  /// `Остановка обновлена`
  String get notificationStop {
    return Intl.message(
      'Остановка обновлена',
      name: 'notificationStop',
      desc: '',
      args: [],
    );
  }

  /// `Данные аккаунта обновлены`
  String get notificationAccount {
    return Intl.message(
      'Данные аккаунта обновлены',
      name: 'notificationAccount',
      desc: '',
      args: [],
    );
  }

  /// `Аккаунт создан`
  String get notificationAccountCreated {
    return Intl.message(
      'Аккаунт создан',
      name: 'notificationAccountCreated',
      desc: '',
      args: [],
    );
  }

  /// `Аккаунт удалён`
  String get notificationAccountDeleted {
    return Intl.message(
      'Аккаунт удалён',
      name: 'notificationAccountDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Пароль изменён`
  String get notificationPassword {
    return Intl.message(
      'Пароль изменён',
      name: 'notificationPassword',
      desc: '',
      args: [],
    );
  }

  /// `Условия оплаты обновлены`
  String get notificationPay {
    return Intl.message(
      'Условия оплаты обновлены',
      name: 'notificationPay',
      desc: '',
      args: [],
    );
  }

  /// `Агентурная ставка обновлена`
  String get notificationAgencyPay {
    return Intl.message(
      'Агентурная ставка обновлена',
      name: 'notificationAgencyPay',
      desc: '',
      args: [],
    );
  }

  /// `Роли обновлены`
  String get notificationRole {
    return Intl.message(
      'Роли обновлены',
      name: 'notificationRole',
      desc: '',
      args: [],
    );
  }

  /// `Место работы обновлено`
  String get notificationWorkplace {
    return Intl.message(
      'Место работы обновлено',
      name: 'notificationWorkplace',
      desc: '',
      args: [],
    );
  }

  /// `Рабочий день обновлён`
  String get notificationWorkday {
    return Intl.message(
      'Рабочий день обновлён',
      name: 'notificationWorkday',
      desc: '',
      args: [],
    );
  }

  /// `Обновление в BC`
  String get notificationUpdate {
    return Intl.message(
      'Обновление в BC',
      name: 'notificationUpdate',
      desc: '',
      args: [],
    );
  }

  /// `Введите сумму от 0,01 до 1 000 000 Kč.`
  String get advanceAmountInvalid {
    return Intl.message(
      'Введите сумму от 0,01 до 1 000 000 Kč.',
      name: 'advanceAmountInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Администратор рассмотрит заявку. Одобренный аванс будет учтён в зарплатном отчёте и вычтен из суммы к выплате.`
  String get advanceRequestHint {
    return Intl.message(
      'Администратор рассмотрит заявку. Одобренный аванс будет учтён в зарплатном отчёте и вычтен из суммы к выплате.',
      name: 'advanceRequestHint',
      desc: '',
      args: [],
    );
  }

  /// `Довоз и адрес`
  String get profileTransport {
    return Intl.message(
      'Довоз и адрес',
      name: 'profileTransport',
      desc: '',
      args: [],
    );
  }

  /// `Сначала назначьте сотруднику активное место работы.`
  String get errorWorkplaceRequired {
    return Intl.message(
      'Сначала назначьте сотруднику активное место работы.',
      name: 'errorWorkplaceRequired',
      desc: '',
      args: [],
    );
  }

  /// `Выберите действующие типы смен для места работы сотрудника.`
  String get errorRotationShift {
    return Intl.message(
      'Выберите действующие типы смен для места работы сотрудника.',
      name: 'errorRotationShift',
      desc: '',
      args: [],
    );
  }

  /// `Эта заявка уже рассмотрена. Обновите список.`
  String get errorAdvanceReviewed {
    return Intl.message(
      'Эта заявка уже рассмотрена. Обновите список.',
      name: 'errorAdvanceReviewed',
      desc: '',
      args: [],
    );
  }

  /// `Рейс · дата и смена`
  String get tripSelection {
    return Intl.message(
      'Рейс · дата и смена',
      name: 'tripSelection',
      desc: '',
      args: [],
    );
  }

  /// `Только для выбранной даты и смены. (+1) — следующие сутки.`
  String get tripStopTimesHint {
    return Intl.message(
      'Только для выбранной даты и смены. (+1) — следующие сутки.',
      name: 'tripStopTimesHint',
      desc: '',
      args: [],
    );
  }

  /// `По расписанию маршрута`
  String get tripStopReset {
    return Intl.message(
      'По расписанию маршрута',
      name: 'tripStopReset',
      desc: '',
      args: [],
    );
  }

  /// `Постоянные`
  String get tripSeriesTab {
    return Intl.message(
      'Постоянные',
      name: 'tripSeriesTab',
      desc: '',
      args: [],
    );
  }

  /// `Добавить постоянный рейс`
  String get tripSeriesAdd {
    return Intl.message(
      'Добавить постоянный рейс',
      name: 'tripSeriesAdd',
      desc: '',
      args: [],
    );
  }

  /// `Новый постоянный рейс`
  String get tripSeriesNew {
    return Intl.message(
      'Новый постоянный рейс',
      name: 'tripSeriesNew',
      desc: '',
      args: [],
    );
  }

  /// `Изменить постоянный рейс`
  String get tripSeriesEdit {
    return Intl.message(
      'Изменить постоянный рейс',
      name: 'tripSeriesEdit',
      desc: '',
      args: [],
    );
  }

  /// `Один рейс на все дни: название, место работы, остановки и время выезда.`
  String get tripSeriesHint {
    return Intl.message(
      'Один рейс на все дни: название, место работы, остановки и время выезда.',
      name: 'tripSeriesHint',
      desc: '',
      args: [],
    );
  }

  /// `Дни рейса`
  String get tripSeriesDays {
    return Intl.message(
      'Дни рейса',
      name: 'tripSeriesDays',
      desc: '',
      args: [],
    );
  }

  /// `По умолчанию — рабочие дни выбранной смены.`
  String get tripSeriesDaysHint {
    return Intl.message(
      'По умолчанию — рабочие дни выбранной смены.',
      name: 'tripSeriesDaysHint',
      desc: '',
      args: [],
    );
  }

  /// `Обычное время выезда`
  String get tripSeriesUsualTime {
    return Intl.message(
      'Обычное время выезда',
      name: 'tripSeriesUsualTime',
      desc: '',
      args: [],
    );
  }

  /// `Время отправления по дням`
  String get tripSeriesTimes {
    return Intl.message(
      'Время отправления по дням',
      name: 'tripSeriesTimes',
      desc: '',
      args: [],
    );
  }

  /// `Нажмите на время дня, чтобы задать для него другое.`
  String get tripSeriesTimesHint {
    return Intl.message(
      'Нажмите на время дня, чтобы задать для него другое.',
      name: 'tripSeriesTimesHint',
      desc: '',
      args: [],
    );
  }

  /// `Вернуть обычное время`
  String get tripSeriesDayReset {
    return Intl.message(
      'Вернуть обычное время',
      name: 'tripSeriesDayReset',
      desc: '',
      args: [],
    );
  }

  /// `Действует с`
  String get tripSeriesValidFrom {
    return Intl.message(
      'Действует с',
      name: 'tripSeriesValidFrom',
      desc: '',
      args: [],
    );
  }

  /// `Действует по`
  String get tripSeriesValidUntil {
    return Intl.message(
      'Действует по',
      name: 'tripSeriesValidUntil',
      desc: '',
      args: [],
    );
  }

  /// `Без срока`
  String get tripSeriesNoEnd {
    return Intl.message(
      'Без срока',
      name: 'tripSeriesNoEnd',
      desc: '',
      args: [],
    );
  }

  /// `Особые даты`
  String get tripSeriesExceptions {
    return Intl.message(
      'Особые даты',
      name: 'tripSeriesExceptions',
      desc: '',
      args: [],
    );
  }

  /// `Другое время или день без рейса на конкретную дату.`
  String get tripSeriesExceptionsHint {
    return Intl.message(
      'Другое время или день без рейса на конкретную дату.',
      name: 'tripSeriesExceptionsHint',
      desc: '',
      args: [],
    );
  }

  /// `Добавить дату`
  String get tripSeriesAddDate {
    return Intl.message(
      'Добавить дату',
      name: 'tripSeriesAddDate',
      desc: '',
      args: [],
    );
  }

  /// `Рейса нет`
  String get tripSeriesNoTrip {
    return Intl.message(
      'Рейса нет',
      name: 'tripSeriesNoTrip',
      desc: '',
      args: [],
    );
  }

  /// `Другое время`
  String get tripSeriesOtherTime {
    return Intl.message(
      'Другое время',
      name: 'tripSeriesOtherTime',
      desc: '',
      args: [],
    );
  }

  /// `Смена заканчивается после полуночи: рейс уходит на следующий день.`
  String get tripSeriesNextDay {
    return Intl.message(
      'Смена заканчивается после полуночи: рейс уходит на следующий день.',
      name: 'tripSeriesNextDay',
      desc: '',
      args: [],
    );
  }

  /// `Постоянных рейсов нет`
  String get tripSeriesEmptyTitle {
    return Intl.message(
      'Постоянных рейсов нет',
      name: 'tripSeriesEmptyTitle',
      desc: '',
      args: [],
    );
  }

  /// `Создайте один рейс на все дни смены вместо отдельных рейсов на каждую дату.`
  String get tripSeriesEmptyHint {
    return Intl.message(
      'Создайте один рейс на все дни смены вместо отдельных рейсов на каждую дату.',
      name: 'tripSeriesEmptyHint',
      desc: '',
      args: [],
    );
  }

  /// `Постоянный рейс создан`
  String get tripSeriesCreated {
    return Intl.message(
      'Постоянный рейс создан',
      name: 'tripSeriesCreated',
      desc: '',
      args: [],
    );
  }

  /// `Постоянный рейс сохранён`
  String get tripSeriesSaved {
    return Intl.message(
      'Постоянный рейс сохранён',
      name: 'tripSeriesSaved',
      desc: '',
      args: [],
    );
  }

  /// `Постоянный рейс удалён`
  String get tripSeriesDeleted {
    return Intl.message(
      'Постоянный рейс удалён',
      name: 'tripSeriesDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Удалить постоянный рейс?`
  String get tripSeriesDeleteTitle {
    return Intl.message(
      'Удалить постоянный рейс?',
      name: 'tripSeriesDeleteTitle',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы «{p0}» на будущие дни будут убраны. Уже начатые и прошедшие останутся.`
  String tripSeriesDeleteConfirm(Object p0) {
    return Intl.message(
      'Рейсы «$p0» на будущие дни будут убраны. Уже начатые и прошедшие останутся.',
      name: 'tripSeriesDeleteConfirm',
      desc: '',
      args: [p0],
    );
  }

  /// `Не удалось сохранить постоянный рейс`
  String get tripSeriesSaveFailed {
    return Intl.message(
      'Не удалось сохранить постоянный рейс',
      name: 'tripSeriesSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось удалить постоянный рейс`
  String get tripSeriesDeleteFailed {
    return Intl.message(
      'Не удалось удалить постоянный рейс',
      name: 'tripSeriesDeleteFailed',
      desc: '',
      args: [],
    );
  }

  /// `Постоянный рейс`
  String get tripSeriesBadge {
    return Intl.message(
      'Постоянный рейс',
      name: 'tripSeriesBadge',
      desc: '',
      args: [],
    );
  }

  /// `до {p0}`
  String tripSeriesUntil(Object p0) {
    return Intl.message(
      'до $p0',
      name: 'tripSeriesUntil',
      desc: '',
      args: [p0],
    );
  }

  /// `Для всех дней рейса, от времени отправления. (+1) — следующие сутки.`
  String get tripSeriesStopTimesHint {
    return Intl.message(
      'Для всех дней рейса, от времени отправления. (+1) — следующие сутки.',
      name: 'tripSeriesStopTimesHint',
      desc: '',
      args: [],
    );
  }

  /// `Смена начинается вскоре после полуночи: рейс уходит накануне дня смены.`
  String get tripSeriesPreviousDay {
    return Intl.message(
      'Смена начинается вскоре после полуночи: рейс уходит накануне дня смены.',
      name: 'tripSeriesPreviousDay',
      desc: '',
      args: [],
    );
  }

  /// `Постоянный рейс не найден`
  String get tripSeriesNotFound {
    return Intl.message(
      'Постоянный рейс не найден',
      name: 'tripSeriesNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Дата окончания не может быть раньше даты начала`
  String get tripSeriesRangeInvalid {
    return Intl.message(
      'Дата окончания не может быть раньше даты начала',
      name: 'tripSeriesRangeInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Выберите хотя бы один день рейса`
  String get tripSeriesDaysRequired {
    return Intl.message(
      'Выберите хотя бы один день рейса',
      name: 'tripSeriesDaysRequired',
      desc: '',
      args: [],
    );
  }

  /// `Особая дата`
  String get tripSeriesSpecialDay {
    return Intl.message(
      'Особая дата',
      name: 'tripSeriesSpecialDay',
      desc: '',
      args: [],
    );
  }

  /// `с {p0}`
  String tripSeriesFrom(Object p0) {
    return Intl.message('с $p0', name: 'tripSeriesFrom', desc: '', args: [p0]);
  }

  /// `Название, смена, водитель или автобус`
  String get tripSeriesSearch {
    return Intl.message(
      'Название, смена, водитель или автобус',
      name: 'tripSeriesSearch',
      desc: '',
      args: [],
    );
  }

  /// `Прибытие должно быть после выезда и в пределах 48 часов.`
  String get tripStopTimeInvalid {
    return Intl.message(
      'Прибытие должно быть после выезда и в пределах 48 часов.',
      name: 'tripStopTimeInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Остановка довоза`
  String get boardingStopTitle {
    return Intl.message(
      'Остановка довоза',
      name: 'boardingStopTitle',
      desc: '',
      args: [],
    );
  }

  /// `Выберите остановку из общего справочника. Назначение действует с выбранной даты.`
  String get boardingStopHint {
    return Intl.message(
      'Выберите остановку из общего справочника. Назначение действует с выбранной даты.',
      name: 'boardingStopHint',
      desc: '',
      args: [],
    );
  }

  /// `Сначала назначьте рабочему место работы и создайте для него маршрут с остановками.`
  String get boardingStopNoRoutes {
    return Intl.message(
      'Сначала назначьте рабочему место работы и создайте для него маршрут с остановками.',
      name: 'boardingStopNoRoutes',
      desc: '',
      args: [],
    );
  }

  /// `Остановка довоза назначена`
  String get boardingStopSaved {
    return Intl.message(
      'Остановка довоза назначена',
      name: 'boardingStopSaved',
      desc: '',
      args: [],
    );
  }

  /// `Снять назначение`
  String get boardingStopRemove {
    return Intl.message(
      'Снять назначение',
      name: 'boardingStopRemove',
      desc: '',
      args: [],
    );
  }

  /// `Назначение остановки снято`
  String get boardingStopRemoved {
    return Intl.message(
      'Назначение остановки снято',
      name: 'boardingStopRemoved',
      desc: '',
      args: [],
    );
  }

  /// `Выберите остановку`
  String get boardingStopNone {
    return Intl.message(
      'Выберите остановку',
      name: 'boardingStopNone',
      desc: '',
      args: [],
    );
  }

  /// `Добро пожаловать`
  String get welcome {
    return Intl.message(
      'Добро пожаловать',
      name: 'welcome',
      desc: '',
      args: [],
    );
  }

  /// `Логин`
  String get login {
    return Intl.message('Логин', name: 'login', desc: '', args: []);
  }

  /// `Пароль`
  String get password {
    return Intl.message('Пароль', name: 'password', desc: '', args: []);
  }

  /// `Войти`
  String get signIn {
    return Intl.message('Войти', name: 'signIn', desc: '', args: []);
  }

  /// `Нет публичной регистрации. Аккаунт создаёт администратор.`
  String get noPublicRegistration {
    return Intl.message(
      'Нет публичной регистрации. Аккаунт создаёт администратор.',
      name: 'noPublicRegistration',
      desc: '',
      args: [],
    );
  }

  /// `Меню аккаунта`
  String get accountMenu {
    return Intl.message(
      'Меню аккаунта',
      name: 'accountMenu',
      desc: '',
      args: [],
    );
  }

  /// `Выйти`
  String get logout {
    return Intl.message('Выйти', name: 'logout', desc: '', args: []);
  }

  /// `Выйти из аккаунта`
  String get logoutAccount {
    return Intl.message(
      'Выйти из аккаунта',
      name: 'logoutAccount',
      desc: '',
      args: [],
    );
  }

  /// `Обзор`
  String get overview {
    return Intl.message('Обзор', name: 'overview', desc: '', args: []);
  }

  /// `Сотрудники`
  String get employees {
    return Intl.message('Сотрудники', name: 'employees', desc: '', args: []);
  }

  /// `Справочники`
  String get directories {
    return Intl.message('Справочники', name: 'directories', desc: '', args: []);
  }

  /// `Смены`
  String get shifts {
    return Intl.message('Смены', name: 'shifts', desc: '', args: []);
  }

  /// `Маршруты`
  String get routes {
    return Intl.message('Маршруты', name: 'routes', desc: '', args: []);
  }

  /// `Транспорт`
  String get transport {
    return Intl.message('Транспорт', name: 'transport', desc: '', args: []);
  }

  /// `Карта`
  String get map {
    return Intl.message('Карта', name: 'map', desc: '', args: []);
  }

  /// `Настройки`
  String get settings {
    return Intl.message('Настройки', name: 'settings', desc: '', args: []);
  }

  /// `Маршрут`
  String get route {
    return Intl.message('Маршрут', name: 'route', desc: '', args: []);
  }

  /// `Люди`
  String get people {
    return Intl.message('Люди', name: 'people', desc: '', args: []);
  }

  /// `Отчёты`
  String get reports {
    return Intl.message('Отчёты', name: 'reports', desc: '', args: []);
  }

  /// `Главная`
  String get home {
    return Intl.message('Главная', name: 'home', desc: '', args: []);
  }

  /// `Довоз`
  String get commute {
    return Intl.message('Довоз', name: 'commute', desc: '', args: []);
  }

  /// `Команда`
  String get team {
    return Intl.message('Команда', name: 'team', desc: '', args: []);
  }

  /// `Администратор`
  String get administrator {
    return Intl.message(
      'Администратор',
      name: 'administrator',
      desc: '',
      args: [],
    );
  }

  /// `Водитель`
  String get driver {
    return Intl.message('Водитель', name: 'driver', desc: '', args: []);
  }

  /// `Сотрудник`
  String get employee {
    return Intl.message('Сотрудник', name: 'employee', desc: '', args: []);
  }

  /// `Персонализация приложения и данные аккаунта`
  String get settingsSubtitle {
    return Intl.message(
      'Персонализация приложения и данные аккаунта',
      name: 'settingsSubtitle',
      desc: '',
      args: [],
    );
  }

  /// `Тема приложения`
  String get appTheme {
    return Intl.message(
      'Тема приложения',
      name: 'appTheme',
      desc: '',
      args: [],
    );
  }

  /// `Светлая`
  String get lightTheme {
    return Intl.message('Светлая', name: 'lightTheme', desc: '', args: []);
  }

  /// `Тёмная`
  String get darkTheme {
    return Intl.message('Тёмная', name: 'darkTheme', desc: '', args: []);
  }

  /// `Системная`
  String get systemTheme {
    return Intl.message('Системная', name: 'systemTheme', desc: '', args: []);
  }

  /// `Язык`
  String get language {
    return Intl.message('Язык', name: 'language', desc: '', args: []);
  }

  /// `Русский`
  String get russian {
    return Intl.message('Русский', name: 'russian', desc: '', args: []);
  }

  /// `Čeština`
  String get czech {
    return Intl.message('Čeština', name: 'czech', desc: '', args: []);
  }

  /// `Українська`
  String get ukrainian {
    return Intl.message('Українська', name: 'ukrainian', desc: '', args: []);
  }

  /// `Обновить`
  String get refresh {
    return Intl.message('Обновить', name: 'refresh', desc: '', args: []);
  }

  /// `Не удалось сохранить настройки`
  String get saveError {
    return Intl.message(
      'Не удалось сохранить настройки',
      name: 'saveError',
      desc: '',
      args: [],
    );
  }

  /// `English`
  String get english {
    return Intl.message('English', name: 'english', desc: '', args: []);
  }

  /// `Водитель не назначен`
  String get m0 {
    return Intl.message('Водитель не назначен', name: 'm0', desc: '', args: []);
  }

  /// `Добрый день, {p0}`
  String m1(Object p0) {
    return Intl.message('Добрый день, $p0', name: 'm1', desc: '', args: [p0]);
  }

  /// `Сводка BC на сегодня`
  String get m2 {
    return Intl.message('Сводка BC на сегодня', name: 'm2', desc: '', args: []);
  }

  /// `Создать аккаунт`
  String get m3 {
    return Intl.message('Создать аккаунт', name: 'm3', desc: '', args: []);
  }

  /// `Водителей`
  String get m7 {
    return Intl.message('Водителей', name: 'm7', desc: '', args: []);
  }

  /// `Заявки на смены`
  String get m8 {
    return Intl.message('Заявки на смены', name: 'm8', desc: '', args: []);
  }

  /// `Нет новых заявок`
  String get m9 {
    return Intl.message('Нет новых заявок', name: 'm9', desc: '', args: []);
  }

  /// `Требуют решения`
  String get m10 {
    return Intl.message('Требуют решения', name: 'm10', desc: '', args: []);
  }

  /// `Требует внимания`
  String get m11 {
    return Intl.message('Требует внимания', name: 'm11', desc: '', args: []);
  }

  /// `Заявки и изменения на ближайшие смены`
  String get m12 {
    return Intl.message(
      'Заявки и изменения на ближайшие смены',
      name: 'm12',
      desc: '',
      args: [],
    );
  }

  /// `Все заявки обработаны`
  String get m13 {
    return Intl.message(
      'Все заявки обработаны',
      name: 'm13',
      desc: '',
      args: [],
    );
  }

  /// `Новые заявки на дополнительные смены появятся здесь.`
  String get m14 {
    return Intl.message(
      'Новые заявки на дополнительные смены появятся здесь.',
      name: 'm14',
      desc: '',
      args: [],
    );
  }

  /// `Довоз сегодня`
  String get m15 {
    return Intl.message('Довоз сегодня', name: 'm15', desc: '', args: []);
  }

  /// `Активных маршрутов нет`
  String get m16 {
    return Intl.message(
      'Активных маршрутов нет',
      name: 'm16',
      desc: '',
      args: [],
    );
  }

  /// `Создайте маршрут в разделе «Маршруты».`
  String get m17 {
    return Intl.message(
      'Создайте маршрут в разделе «Маршруты».',
      name: 'm17',
      desc: '',
      args: [],
    );
  }

  /// `{p0} остановок`
  String m18(Object p0) {
    return Intl.message('$p0 остановок', name: 'm18', desc: '', args: [p0]);
  }

  /// `Старт {p0}`
  String m19(Object p0) {
    return Intl.message('Старт $p0', name: 'm19', desc: '', args: [p0]);
  }

  /// `Смена одобрена`
  String get m20 {
    return Intl.message('Смена одобрена', name: 'm20', desc: '', args: []);
  }

  /// `Заявка отклонена`
  String get m21 {
    return Intl.message('Заявка отклонена', name: 'm21', desc: '', args: []);
  }

  /// `Сотрудник`
  String get m22 {
    return Intl.message('Сотрудник', name: 'm22', desc: '', args: []);
  }

  /// `Отклонить`
  String get m23 {
    return Intl.message('Отклонить', name: 'm23', desc: '', args: []);
  }

  /// `Одобрить`
  String get m24 {
    return Intl.message('Одобрить', name: 'm24', desc: '', args: []);
  }

  /// `Не удалось выгрузить XLSX`
  String get m25 {
    return Intl.message(
      'Не удалось выгрузить XLSX',
      name: 'm25',
      desc: '',
      args: [],
    );
  }

  /// `Сохранить список сотрудников`
  String get m26 {
    return Intl.message(
      'Сохранить список сотрудников',
      name: 'm26',
      desc: '',
      args: [],
    );
  }

  /// `Список сотрудников сохранён`
  String get m27 {
    return Intl.message(
      'Список сотрудников сохранён',
      name: 'm27',
      desc: '',
      args: [],
    );
  }

  /// `Выберите один файл XLSX`
  String get m28 {
    return Intl.message(
      'Выберите один файл XLSX',
      name: 'm28',
      desc: '',
      args: [],
    );
  }

  /// `Выберите файл XLSX`
  String get m29 {
    return Intl.message('Выберите файл XLSX', name: 'm29', desc: '', args: []);
  }

  /// `Файл XLSX должен быть размером до 5 МБ`
  String get m30 {
    return Intl.message(
      'Файл XLSX должен быть размером до 5 МБ',
      name: 'm30',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось импортировать XLSX`
  String get m31 {
    return Intl.message(
      'Не удалось импортировать XLSX',
      name: 'm31',
      desc: '',
      args: [],
    );
  }

  /// `Импорт завершён: {p0} создано, {p1} обновлено`
  String m32(Object p0, Object p1) {
    return Intl.message(
      'Импорт завершён: $p0 создано, $p1 обновлено',
      name: 'm32',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Сотрудники`
  String get m33 {
    return Intl.message('Сотрудники', name: 'm33', desc: '', args: []);
  }

  /// `{p0} аккаунтов в системе`
  String m34(Object p0) {
    return Intl.message(
      '$p0 аккаунтов в системе',
      name: 'm34',
      desc: '',
      args: [p0],
    );
  }

  /// `Импорт XLSX`
  String get m35 {
    return Intl.message('Импорт XLSX', name: 'm35', desc: '', args: []);
  }

  /// `Экспорт XLSX`
  String get m36 {
    return Intl.message('Экспорт XLSX', name: 'm36', desc: '', args: []);
  }

  /// `Создать`
  String get m37 {
    return Intl.message('Создать', name: 'm37', desc: '', args: []);
  }

  /// `Найти по имени, логину или месту работы`
  String get m38 {
    return Intl.message(
      'Найти по имени, логину или месту работы',
      name: 'm38',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудники не найдены`
  String get m39 {
    return Intl.message(
      'Сотрудники не найдены',
      name: 'm39',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут`
  String get m40 {
    return Intl.message('Маршрут', name: 'm40', desc: '', args: []);
  }

  /// `Жильё · {p0} Kč/мес.`
  String m41(Object p0) {
    return Intl.message(
      'Жильё · $p0 Kč/мес.',
      name: 'm41',
      desc: '',
      args: [p0],
    );
  }

  /// `Без жилья`
  String get m42 {
    return Intl.message('Без жилья', name: 'm42', desc: '', args: []);
  }

  /// `С {p0}`
  String m43(Object p0) {
    return Intl.message('С $p0', name: 'm43', desc: '', args: [p0]);
  }

  /// `Роль`
  String get m44 {
    return Intl.message('Роль', name: 'm44', desc: '', args: []);
  }

  /// `Маршрут / место`
  String get m45 {
    return Intl.message('Маршрут / место', name: 'm45', desc: '', args: []);
  }

  /// `Город`
  String get m46 {
    return Intl.message('Город', name: 'm46', desc: '', args: []);
  }

  /// `Оплата`
  String get m47 {
    return Intl.message('Оплата', name: 'm47', desc: '', args: []);
  }

  /// `Агентурная ставка`
  String get m48 {
    return Intl.message('Агентурная ставка', name: 'm48', desc: '', args: []);
  }

  /// `Жильё`
  String get m49 {
    return Intl.message('Жильё', name: 'm49', desc: '', args: []);
  }

  /// `Первый выход`
  String get m50 {
    return Intl.message('Первый выход', name: 'm50', desc: '', args: []);
  }

  /// `Статус`
  String get m51 {
    return Intl.message('Статус', name: 'm51', desc: '', args: []);
  }

  /// `Фикс. {p0}`
  String m52(Object p0) {
    return Intl.message('Фикс. $p0', name: 'm52', desc: '', args: [p0]);
  }

  /// `{p0} Kč/мес.`
  String m53(Object p0) {
    return Intl.message('$p0 Kč/мес.', name: 'm53', desc: '', args: [p0]);
  }

  /// `Не предоставляется`
  String get m54 {
    return Intl.message('Не предоставляется', name: 'm54', desc: '', args: []);
  }

  /// `Активен`
  String get m55 {
    return Intl.message('Активен', name: 'm55', desc: '', args: []);
  }

  /// `Отключён`
  String get m56 {
    return Intl.message('Отключён', name: 'm56', desc: '', args: []);
  }

  /// `Действия с аккаунтом`
  String get m57 {
    return Intl.message(
      'Действия с аккаунтом',
      name: 'm57',
      desc: '',
      args: [],
    );
  }

  /// `Изменить`
  String get m58 {
    return Intl.message('Изменить', name: 'm58', desc: '', args: []);
  }

  /// `Удалить`
  String get m59 {
    return Intl.message('Удалить', name: 'm59', desc: '', args: []);
  }

  /// `Удалить аккаунт?`
  String get m60 {
    return Intl.message('Удалить аккаунт?', name: 'm60', desc: '', args: []);
  }

  /// `{p0}: профиль, фото, сессии, смены, сверхчасы, геопозиции и данные о зарплате будут удалены без возможности восстановления. Данные других сотрудников сохранятся без ссылки на этот аккаунт.`
  String m61(Object p0) {
    return Intl.message(
      '$p0: профиль, фото, сессии, смены, сверхчасы, геопозиции и данные о зарплате будут удалены без возможности восстановления. Данные других сотрудников сохранятся без ссылки на этот аккаунт.',
      name: 'm61',
      desc: '',
      args: [p0],
    );
  }

  /// `Отмена`
  String get m62 {
    return Intl.message('Отмена', name: 'm62', desc: '', args: []);
  }

  /// `Аккаунт удалён`
  String get m63 {
    return Intl.message('Аккаунт удалён', name: 'm63', desc: '', args: []);
  }

  /// `Ошибка`
  String get m64 {
    return Intl.message('Ошибка', name: 'm64', desc: '', args: []);
  }

  /// `Справочники`
  String get m65 {
    return Intl.message('Справочники', name: 'm65', desc: '', args: []);
  }

  /// `Роли и места работы, доступные в системе`
  String get m66 {
    return Intl.message(
      'Роли и места работы, доступные в системе',
      name: 'm66',
      desc: '',
      args: [],
    );
  }

  /// `Роли`
  String get m67 {
    return Intl.message('Роли', name: 'm67', desc: '', args: []);
  }

  /// `Системную роль удалить нельзя`
  String get m69 {
    return Intl.message(
      'Системную роль удалить нельзя',
      name: 'm69',
      desc: '',
      args: [],
    );
  }

  /// `Удалить роль`
  String get m70 {
    return Intl.message('Удалить роль', name: 'm70', desc: '', args: []);
  }

  /// `Места работы`
  String get m71 {
    return Intl.message('Места работы', name: 'm71', desc: '', args: []);
  }

  /// `Новое место`
  String get m72 {
    return Intl.message('Новое место', name: 'm72', desc: '', args: []);
  }

  /// `Удалить место работы`
  String get m73 {
    return Intl.message(
      'Удалить место работы',
      name: 'm73',
      desc: '',
      args: [],
    );
  }

  /// `Пока пусто`
  String get m74 {
    return Intl.message('Пока пусто', name: 'm74', desc: '', args: []);
  }

  /// `Маршруты`
  String get m75 {
    return Intl.message('Маршруты', name: 'm75', desc: '', args: []);
  }

  /// `Остановки и плановое время прибытия автобуса`
  String get m76 {
    return Intl.message(
      'Остановки и плановое время прибытия автобуса',
      name: 'm76',
      desc: '',
      args: [],
    );
  }

  /// `Новый маршрут`
  String get m77 {
    return Intl.message('Новый маршрут', name: 'm77', desc: '', args: []);
  }

  /// `Маршрутов пока нет`
  String get m78 {
    return Intl.message('Маршрутов пока нет', name: 'm78', desc: '', args: []);
  }

  /// `Создайте маршрут, затем его можно будет назначить водителю.`
  String get m79 {
    return Intl.message(
      'Создайте маршрут, затем его можно будет назначить водителю.',
      name: 'm79',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · старт {p1}`
  String m80(Object p0, Object p1) {
    return Intl.message(
      '$p0 · старт $p1',
      name: 'm80',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Изменить маршрут`
  String get m81 {
    return Intl.message('Изменить маршрут', name: 'm81', desc: '', args: []);
  }

  /// `Остановки не добавлены`
  String get m82 {
    return Intl.message(
      'Остановки не добавлены',
      name: 'm82',
      desc: '',
      args: [],
    );
  }

  /// `Плановое прибытие`
  String get m83 {
    return Intl.message('Плановое прибытие', name: 'm83', desc: '', args: []);
  }

  /// `Время старта укажите в формате ЧЧ:ММ`
  String get m84 {
    return Intl.message(
      'Время старта укажите в формате ЧЧ:ММ',
      name: 'm84',
      desc: '',
      args: [],
    );
  }

  /// `Выберите место работы для маршрута`
  String get m85 {
    return Intl.message(
      'Выберите место работы для маршрута',
      name: 'm85',
      desc: '',
      args: [],
    );
  }

  /// `Добавьте хотя бы одну остановку`
  String get m86 {
    return Intl.message(
      'Добавьте хотя бы одну остановку',
      name: 'm86',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить`
  String get m87 {
    return Intl.message(
      'Не удалось сохранить',
      name: 'm87',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут обновлён`
  String get m88 {
    return Intl.message('Маршрут обновлён', name: 'm88', desc: '', args: []);
  }

  /// `Маршрут создан`
  String get m89 {
    return Intl.message('Маршрут создан', name: 'm89', desc: '', args: []);
  }

  /// `Закрыть`
  String get m90 {
    return Intl.message('Закрыть', name: 'm90', desc: '', args: []);
  }

  /// `Код *`
  String get m91 {
    return Intl.message('Код *', name: 'm91', desc: '', args: []);
  }

  /// `1–32: буквы, цифры, - или _`
  String get m92 {
    return Intl.message(
      '1–32: буквы, цифры, - или _',
      name: 'm92',
      desc: '',
      args: [],
    );
  }

  /// `Название *`
  String get m93 {
    return Intl.message('Название *', name: 'm93', desc: '', args: []);
  }

  /// `Место работы *`
  String get m94 {
    return Intl.message('Место работы *', name: 'm94', desc: '', args: []);
  }

  /// `Выберите место работы`
  String get m95 {
    return Intl.message(
      'Выберите место работы',
      name: 'm95',
      desc: '',
      args: [],
    );
  }

  /// `Старт *`
  String get m96 {
    return Intl.message('Старт *', name: 'm96', desc: '', args: []);
  }

  /// `ЧЧ:ММ`
  String get m97 {
    return Intl.message('ЧЧ:ММ', name: 'm97', desc: '', args: []);
  }

  /// `Направление`
  String get m98 {
    return Intl.message('Направление', name: 'm98', desc: '', args: []);
  }

  /// `На работу`
  String get m99 {
    return Intl.message('На работу', name: 'm99', desc: '', args: []);
  }

  /// `С работы`
  String get m100 {
    return Intl.message('С работы', name: 'm100', desc: '', args: []);
  }

  /// `Маршрут активен`
  String get m101 {
    return Intl.message('Маршрут активен', name: 'm101', desc: '', args: []);
  }

  /// `Остановки`
  String get m102 {
    return Intl.message('Остановки', name: 'm102', desc: '', args: []);
  }

  /// `Добавить`
  String get m103 {
    return Intl.message('Добавить', name: 'm103', desc: '', args: []);
  }

  /// `Укажите плановое прибытие на каждую остановку. Порядок меняется стрелками.`
  String get m104 {
    return Intl.message(
      'Укажите плановое прибытие на каждую остановку. Порядок меняется стрелками.',
      name: 'm104',
      desc: '',
      args: [],
    );
  }

  /// `Сохранить`
  String get m105 {
    return Intl.message('Сохранить', name: 'm105', desc: '', args: []);
  }

  /// `Создать маршрут`
  String get m106 {
    return Intl.message('Создать маршрут', name: 'm106', desc: '', args: []);
  }

  /// `Остановка`
  String get m107 {
    return Intl.message('Остановка', name: 'm107', desc: '', args: []);
  }

  /// `Выше`
  String get m108 {
    return Intl.message('Выше', name: 'm108', desc: '', args: []);
  }

  /// `Ниже`
  String get m109 {
    return Intl.message('Ниже', name: 'm109', desc: '', args: []);
  }

  /// `Удалить остановку`
  String get m110 {
    return Intl.message('Удалить остановку', name: 'm110', desc: '', args: []);
  }

  /// `Адрес *`
  String get m111 {
    return Intl.message('Адрес *', name: 'm111', desc: '', args: []);
  }

  /// `Прибытие *`
  String get m112 {
    return Intl.message('Прибытие *', name: 'm112', desc: '', args: []);
  }

  /// `Не удалось загрузить назначенную остановку`
  String get m113 {
    return Intl.message(
      'Не удалось загрузить назначенную остановку',
      name: 'm113',
      desc: '',
      args: [],
    );
  }

  /// `Аккаунт обновлён`
  String get m114 {
    return Intl.message('Аккаунт обновлён', name: 'm114', desc: '', args: []);
  }

  /// `Аккаунт создан`
  String get m115 {
    return Intl.message('Аккаунт создан', name: 'm115', desc: '', args: []);
  }

  /// `Аккаунт создан, но остановку не удалось сохранить. Откройте редактирование и повторите попытку.`
  String get m116 {
    return Intl.message(
      'Аккаунт создан, но остановку не удалось сохранить. Откройте редактирование и повторите попытку.',
      name: 'm116',
      desc: '',
      args: [],
    );
  }

  /// `Изменить аккаунт`
  String get m117 {
    return Intl.message('Изменить аккаунт', name: 'm117', desc: '', args: []);
  }

  /// `Имя`
  String get m118 {
    return Intl.message('Имя', name: 'm118', desc: '', args: []);
  }

  /// `Фамилия`
  String get m119 {
    return Intl.message('Фамилия', name: 'm119', desc: '', args: []);
  }

  /// `Логин для входа`
  String get m120 {
    return Intl.message('Логин для входа', name: 'm120', desc: '', args: []);
  }

  /// `3–64 символа; начните и закончите буквой или цифрой`
  String get m121 {
    return Intl.message(
      '3–64 символа; начните и закончите буквой или цифрой',
      name: 'm121',
      desc: '',
      args: [],
    );
  }

  /// `Контактный e-mail (необязательно)`
  String get m122 {
    return Intl.message(
      'Контактный e-mail (необязательно)',
      name: 'm122',
      desc: '',
      args: [],
    );
  }

  /// `Проверьте e-mail`
  String get m123 {
    return Intl.message('Проверьте e-mail', name: 'm123', desc: '', args: []);
  }

  /// `Временный пароль пользователя`
  String get m124 {
    return Intl.message(
      'Временный пароль пользователя',
      name: 'm124',
      desc: '',
      args: [],
    );
  }

  /// `Временный пароль`
  String get m125 {
    return Intl.message('Временный пароль', name: 'm125', desc: '', args: []);
  }

  /// `Старый пароль не сохранён; введите новый, чтобы администратор мог его видеть`
  String get m126 {
    return Intl.message(
      'Старый пароль не сохранён; введите новый, чтобы администратор мог его видеть',
      name: 'm126',
      desc: '',
      args: [],
    );
  }

  /// `Минимум 6 символов; виден только администраторам`
  String get m127 {
    return Intl.message(
      'Минимум 6 символов; виден только администраторам',
      name: 'm127',
      desc: '',
      args: [],
    );
  }

  /// `Показать пароль`
  String get m128 {
    return Intl.message('Показать пароль', name: 'm128', desc: '', args: []);
  }

  /// `Скрыть пароль`
  String get m129 {
    return Intl.message('Скрыть пароль', name: 'm129', desc: '', args: []);
  }

  /// `Пароль слишком короткий`
  String get m130 {
    return Intl.message(
      'Пароль слишком короткий',
      name: 'm130',
      desc: '',
      args: [],
    );
  }

  /// `Один аккаунт — одна роль`
  String get m131 {
    return Intl.message(
      'Один аккаунт — одна роль',
      name: 'm131',
      desc: '',
      args: [],
    );
  }

  /// `Выберите роль`
  String get m132 {
    return Intl.message('Выберите роль', name: 'm132', desc: '', args: []);
  }

  /// `Фиксированная зарплата в месяц`
  String get m133 {
    return Intl.message(
      'Фиксированная зарплата в месяц',
      name: 'm133',
      desc: '',
      args: [],
    );
  }

  /// `Назначается администратором; часы водителя не учитываются`
  String get m134 {
    return Intl.message(
      'Назначается администратором; часы водителя не учитываются',
      name: 'm134',
      desc: '',
      args: [],
    );
  }

  /// `Kč/мес.`
  String get m135 {
    return Intl.message('Kč/мес.', name: 'm135', desc: '', args: []);
  }

  /// `Введите сумму от 0 до 999 999,99`
  String get m136 {
    return Intl.message(
      'Введите сумму от 0 до 999 999,99',
      name: 'm136',
      desc: '',
      args: [],
    );
  }

  /// `Ставка в час`
  String get m137 {
    return Intl.message('Ставка в час', name: 'm137', desc: '', args: []);
  }

  /// `Чешских крон за час, например 170 или 170,50`
  String get m138 {
    return Intl.message(
      'Чешских крон за час, например 170 или 170,50',
      name: 'm138',
      desc: '',
      args: [],
    );
  }

  /// `Kč/ч`
  String get m139 {
    return Intl.message('Kč/ч', name: 'm139', desc: '', args: []);
  }

  /// `Агентурная ставка в час`
  String get m140 {
    return Intl.message(
      'Агентурная ставка в час',
      name: 'm140',
      desc: '',
      args: [],
    );
  }

  /// `Видна только администраторам; не показывается рабочему`
  String get m141 {
    return Intl.message(
      'Видна только администраторам; не показывается рабочему',
      name: 'm141',
      desc: '',
      args: [],
    );
  }

  /// `Предоставляется жильё`
  String get m142 {
    return Intl.message(
      'Предоставляется жильё',
      name: 'm142',
      desc: '',
      args: [],
    );
  }

  /// `Администратор назначает ежемесячную сумму за жильё`
  String get m143 {
    return Intl.message(
      'Администратор назначает ежемесячную сумму за жильё',
      name: 'm143',
      desc: '',
      args: [],
    );
  }

  /// `Стоимость жилья в месяц`
  String get m144 {
    return Intl.message(
      'Стоимость жилья в месяц',
      name: 'm144',
      desc: '',
      args: [],
    );
  }

  /// `Сумма, которая взымается ежемесячно`
  String get m145 {
    return Intl.message(
      'Сумма, которая взымается ежемесячно',
      name: 'm145',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут водителя`
  String get m146 {
    return Intl.message('Маршрут водителя', name: 'm146', desc: '', args: []);
  }

  /// `Сначала создайте активный маршрут`
  String get m147 {
    return Intl.message(
      'Сначала создайте активный маршрут',
      name: 'm147',
      desc: '',
      args: [],
    );
  }

  /// `Выберите активный маршрут`
  String get m148 {
    return Intl.message(
      'Выберите активный маршрут',
      name: 'm148',
      desc: '',
      args: [],
    );
  }

  /// `Место работы`
  String get m149 {
    return Intl.message('Место работы', name: 'm149', desc: '', args: []);
  }

  /// `Не назначено`
  String get m150 {
    return Intl.message('Не назначено', name: 'm150', desc: '', args: []);
  }

  /// `Маршрут довоза`
  String get m151 {
    return Intl.message('Маршрут довоза', name: 'm151', desc: '', args: []);
  }

  /// `Доступны активные маршруты выбранного места работы`
  String get m152 {
    return Intl.message(
      'Доступны активные маршруты выбранного места работы',
      name: 'm152',
      desc: '',
      args: [],
    );
  }

  /// `Остановка рабочего`
  String get m153 {
    return Intl.message('Остановка рабочего', name: 'm153', desc: '', args: []);
  }

  /// `Именно на этой остановке будет показано время прибытия автобуса`
  String get m154 {
    return Intl.message(
      'Именно на этой остановке будет показано время прибытия автобуса',
      name: 'm154',
      desc: '',
      args: [],
    );
  }

  /// `Первый выход на работу: не указан`
  String get m155 {
    return Intl.message(
      'Первый выход на работу: не указан',
      name: 'm155',
      desc: '',
      args: [],
    );
  }

  /// `Первый выход на работу: {p0}`
  String m156(Object p0) {
    return Intl.message(
      'Первый выход на работу: $p0',
      name: 'm156',
      desc: '',
      args: [p0],
    );
  }

  /// `Очистить дату`
  String get m157 {
    return Intl.message('Очистить дату', name: 'm157', desc: '', args: []);
  }

  /// `Телефон`
  String get m158 {
    return Intl.message('Телефон', name: 'm158', desc: '', args: []);
  }

  /// `Адрес`
  String get m159 {
    return Intl.message('Адрес', name: 'm159', desc: '', args: []);
  }

  /// `Аккаунт активен`
  String get m160 {
    return Intl.message('Аккаунт активен', name: 'm160', desc: '', args: []);
  }

  /// `Удалить роль?`
  String get m161 {
    return Intl.message('Удалить роль?', name: 'm161', desc: '', args: []);
  }

  /// `Роль «{p0}» будет удалена полностью. Если она назначена аккаунту, сначала снимите её с пользователя.`
  String m162(Object p0) {
    return Intl.message(
      'Роль «$p0» будет удалена полностью. Если она назначена аккаунту, сначала снимите её с пользователя.',
      name: 'm162',
      desc: '',
      args: [p0],
    );
  }

  /// `Роль удалена`
  String get m163 {
    return Intl.message('Роль удалена', name: 'm163', desc: '', args: []);
  }

  /// `Не удалось удалить роль`
  String get m164 {
    return Intl.message(
      'Не удалось удалить роль',
      name: 'm164',
      desc: '',
      args: [],
    );
  }

  /// `Удалить место работы?`
  String get m165 {
    return Intl.message(
      'Удалить место работы?',
      name: 'm165',
      desc: '',
      args: [],
    );
  }

  /// `«{p0}» будет удалено полностью. Удаление доступно, только если с ним не связаны аккаунты, смены и рабочие дни.`
  String m166(Object p0) {
    return Intl.message(
      '«$p0» будет удалено полностью. Удаление доступно, только если с ним не связаны аккаунты, смены и рабочие дни.',
      name: 'm166',
      desc: '',
      args: [p0],
    );
  }

  /// `Место работы удалено`
  String get m167 {
    return Intl.message(
      'Место работы удалено',
      name: 'm167',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось удалить место работы`
  String get m168 {
    return Intl.message(
      'Не удалось удалить место работы',
      name: 'm168',
      desc: '',
      args: [],
    );
  }

  /// `Введите минимум 2 символа`
  String get m170 {
    return Intl.message(
      'Введите минимум 2 символа',
      name: 'm170',
      desc: '',
      args: [],
    );
  }

  /// `Сохраняем…`
  String get m171 {
    return Intl.message('Сохраняем…', name: 'm171', desc: '', args: []);
  }

  /// `Новое место работы`
  String get m172 {
    return Intl.message('Новое место работы', name: 'm172', desc: '', args: []);
  }

  /// `Название`
  String get m173 {
    return Intl.message('Название', name: 'm173', desc: '', args: []);
  }

  /// `Город *`
  String get m174 {
    return Intl.message('Город *', name: 'm174', desc: '', args: []);
  }

  /// `Обязательное поле`
  String get m175 {
    return Intl.message('Обязательное поле', name: 'm175', desc: '', args: []);
  }

  /// `Администратор`
  String get m176 {
    return Intl.message('Администратор', name: 'm176', desc: '', args: []);
  }

  /// `Водитель`
  String get m177 {
    return Intl.message('Водитель', name: 'm177', desc: '', args: []);
  }

  /// `Рабочий`
  String get m178 {
    return Intl.message('Рабочий', name: 'm178', desc: '', args: []);
  }

  /// `Не удалось подготовить файл зарплаты`
  String get m179 {
    return Intl.message(
      'Не удалось подготовить файл зарплаты',
      name: 'm179',
      desc: '',
      args: [],
    );
  }

  /// `Сохранить отчёт по зарплате`
  String get m180 {
    return Intl.message(
      'Сохранить отчёт по зарплате',
      name: 'm180',
      desc: '',
      args: [],
    );
  }

  /// `Отчёт {p0} сохранён`
  String m181(Object p0) {
    return Intl.message(
      'Отчёт $p0 сохранён',
      name: 'm181',
      desc: '',
      args: [p0],
    );
  }

  /// `Не удалось подготовить персональный отчёт`
  String get m182 {
    return Intl.message(
      'Не удалось подготовить персональный отчёт',
      name: 'm182',
      desc: '',
      args: [],
    );
  }

  /// `Сохранить персональный отчёт по зарплате`
  String get m183 {
    return Intl.message(
      'Сохранить персональный отчёт по зарплате',
      name: 'm183',
      desc: '',
      args: [],
    );
  }

  /// `Персональный PDF-отчёт сохранён`
  String get m184 {
    return Intl.message(
      'Персональный PDF-отчёт сохранён',
      name: 'm184',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось подготовить график смен`
  String get m185 {
    return Intl.message(
      'Не удалось подготовить график смен',
      name: 'm185',
      desc: '',
      args: [],
    );
  }

  /// `Чешский график смен PDF сохранён`
  String get m186 {
    return Intl.message(
      'Чешский график смен PDF сохранён',
      name: 'm186',
      desc: '',
      args: [],
    );
  }

  /// `Удалить тип смены?`
  String get m187 {
    return Intl.message('Удалить тип смены?', name: 'm187', desc: '', args: []);
  }

  /// `«{p0}» будет удалена из циклов и точечных назначений. Это действие нельзя отменить.`
  String m188(Object p0) {
    return Intl.message(
      '«$p0» будет удалена из циклов и точечных назначений. Это действие нельзя отменить.',
      name: 'm188',
      desc: '',
      args: [p0],
    );
  }

  /// `Тип смены удалён`
  String get m189 {
    return Intl.message('Тип смены удалён', name: 'm189', desc: '', args: []);
  }

  /// `Не удалось удалить тип смены`
  String get m190 {
    return Intl.message(
      'Не удалось удалить тип смены',
      name: 'm190',
      desc: '',
      args: [],
    );
  }

  /// `Смены и зарплата`
  String get m191 {
    return Intl.message('Смены и зарплата', name: 'm191', desc: '', args: []);
  }

  /// `Типы смен, недельные циклы и отчёты сотрудников`
  String get m192 {
    return Intl.message(
      'Типы смен, недельные циклы и отчёты сотрудников',
      name: 'm192',
      desc: '',
      args: [],
    );
  }

  /// `Зарплата XLSX`
  String get m193 {
    return Intl.message('Зарплата XLSX', name: 'm193', desc: '', args: []);
  }

  /// `Зарплата PDF`
  String get m194 {
    return Intl.message('Зарплата PDF', name: 'm194', desc: '', args: []);
  }

  /// `Новый тип смены`
  String get m195 {
    return Intl.message('Новый тип смены', name: 'm195', desc: '', args: []);
  }

  /// `Активных типов смен`
  String get m196 {
    return Intl.message(
      'Активных типов смен',
      name: 'm196',
      desc: '',
      args: [],
    );
  }

  /// `{p0} для недельных циклов`
  String m197(Object p0) {
    return Intl.message(
      '$p0 для недельных циклов',
      name: 'm197',
      desc: '',
      args: [p0],
    );
  }

  /// `Рабочих для распределения`
  String get m198 {
    return Intl.message(
      'Рабочих для распределения',
      name: 'm198',
      desc: '',
      args: [],
    );
  }

  /// `Рабочие дни настраиваются`
  String get m199 {
    return Intl.message(
      'Рабочие дни настраиваются',
      name: 'm199',
      desc: '',
      args: [],
    );
  }

  /// `Плановый доход сотрудников`
  String get m200 {
    return Intl.message(
      'Плановый доход сотрудников',
      name: 'm200',
      desc: '',
      args: [],
    );
  }

  /// `{p0} Kč жильё`
  String m201(Object p0) {
    return Intl.message('$p0 Kč жильё', name: 'm201', desc: '', args: [p0]);
  }

  /// `К выплате: {p0} Kč`
  String m202(Object p0) {
    return Intl.message(
      'К выплате: $p0 Kč',
      name: 'm202',
      desc: '',
      args: [p0],
    );
  }

  /// `Начисления и сверхчасы за вычетом жилья`
  String get m203 {
    return Intl.message(
      'Начисления и сверхчасы за вычетом жилья',
      name: 'm203',
      desc: '',
      args: [],
    );
  }

  /// `Назначено сверхчасов`
  String get m204 {
    return Intl.message(
      'Назначено сверхчасов',
      name: 'm204',
      desc: '',
      args: [],
    );
  }

  /// `{p0} записей · {p1}`
  String m205(Object p0, Object p1) {
    return Intl.message(
      '$p0 записей · $p1',
      name: 'm205',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Типы смен`
  String get m206 {
    return Intl.message('Типы смен', name: 'm206', desc: '', args: []);
  }

  /// `Администратор задаёт начало, конец и назначение смены`
  String get m207 {
    return Intl.message(
      'Администратор задаёт начало, конец и назначение смены',
      name: 'm207',
      desc: '',
      args: [],
    );
  }

  /// `Типов смен пока нет`
  String get m208 {
    return Intl.message(
      'Типов смен пока нет',
      name: 'm208',
      desc: '',
      args: [],
    );
  }

  /// `Недельная ротация`
  String get m209 {
    return Intl.message('Недельная ротация', name: 'm209', desc: '', args: []);
  }

  /// `Порядок произвольный: каждая строка — следующая неделя цикла`
  String get m210 {
    return Intl.message(
      'Порядок произвольный: каждая строка — следующая неделя цикла',
      name: 'm210',
      desc: '',
      args: [],
    );
  }

  /// `Сначала создайте рабочего и назначьте ему место работы.`
  String get m211 {
    return Intl.message(
      'Сначала создайте рабочего и назначьте ему место работы.',
      name: 'm211',
      desc: '',
      args: [],
    );
  }

  /// `Найти рабочего`
  String get m212 {
    return Intl.message('Найти рабочего', name: 'm212', desc: '', args: []);
  }

  /// `Имя, логин, город или работа`
  String get m213 {
    return Intl.message(
      'Имя, логин, город или работа',
      name: 'm213',
      desc: '',
      args: [],
    );
  }

  /// `Настроить цикл`
  String get m214 {
    return Intl.message('Настроить цикл', name: 'm214', desc: '', args: []);
  }

  /// `Изменить день`
  String get m215 {
    return Intl.message('Изменить день', name: 'm215', desc: '', args: []);
  }

  /// `Первый выход не указан — базовые смены пока не рассчитываются.`
  String get m216 {
    return Intl.message(
      'Первый выход не указан — базовые смены пока не рассчитываются.',
      name: 'm216',
      desc: '',
      args: [],
    );
  }

  /// `Первый выход: {p0}`
  String m217(Object p0) {
    return Intl.message(
      'Первый выход: $p0',
      name: 'm217',
      desc: '',
      args: [p0],
    );
  }

  /// `Сверхчасы`
  String get m218 {
    return Intl.message('Сверхчасы', name: 'm218', desc: '', args: []);
  }

  /// `Отдельные назначения с фиксированной рабочей и агентурной ставкой на дату назначения`
  String get m219 {
    return Intl.message(
      'Отдельные назначения с фиксированной рабочей и агентурной ставкой на дату назначения',
      name: 'm219',
      desc: '',
      args: [],
    );
  }

  /// `Назначить`
  String get m220 {
    return Intl.message('Назначить', name: 'm220', desc: '', args: []);
  }

  /// `За выбранный месяц сверхчасы не назначены`
  String get m221 {
    return Intl.message(
      'За выбранный месяц сверхчасы не назначены',
      name: 'm221',
      desc: '',
      args: [],
    );
  }

  /// `Отчёт по зарплате`
  String get m222 {
    return Intl.message('Отчёт по зарплате', name: 'm222', desc: '', args: []);
  }

  /// `План — назначенные смены; факт — завершённые рабочие дни`
  String get m223 {
    return Intl.message(
      'План — назначенные смены; факт — завершённые рабочие дни',
      name: 'm223',
      desc: '',
      args: [],
    );
  }

  /// `Предыдущий месяц`
  String get m224 {
    return Intl.message('Предыдущий месяц', name: 'm224', desc: '', args: []);
  }

  /// `Следующий месяц`
  String get m225 {
    return Intl.message('Следующий месяц', name: 'm225', desc: '', args: []);
  }

  /// `Загружаем отчёт`
  String get m226 {
    return Intl.message('Загружаем отчёт', name: 'm226', desc: '', args: []);
  }

  /// `За выбранный период сотрудников нет`
  String get m227 {
    return Intl.message(
      'За выбранный период сотрудников нет',
      name: 'm227',
      desc: '',
      args: [],
    );
  }

  /// `Найти сотрудника в отчёте`
  String get m228 {
    return Intl.message(
      'Найти сотрудника в отчёте',
      name: 'm228',
      desc: '',
      args: [],
    );
  }

  /// `Имя, логин, работа, город или телефон`
  String get m229 {
    return Intl.message(
      'Имя, логин, работа, город или телефон',
      name: 'm229',
      desc: '',
      args: [],
    );
  }

  /// `Очистить поиск`
  String get m230 {
    return Intl.message('Очистить поиск', name: 'm230', desc: '', args: []);
  }

  /// `Введите запрос, чтобы показать сотрудника`
  String get m231 {
    return Intl.message(
      'Введите запрос, чтобы показать сотрудника',
      name: 'm231',
      desc: '',
      args: [],
    );
  }

  /// `Список появится после ввода имени, логина или других данных`
  String get m232 {
    return Intl.message(
      'Список появится после ввода имени, логина или других данных',
      name: 'm232',
      desc: '',
      args: [],
    );
  }

  /// `Измените запрос или очистите поиск`
  String get m233 {
    return Intl.message(
      'Измените запрос или очистите поиск',
      name: 'm233',
      desc: '',
      args: [],
    );
  }

  /// `Точечная смена · {p0}`
  String m234(Object p0) {
    return Intl.message(
      'Точечная смена · $p0',
      name: 'm234',
      desc: '',
      args: [p0],
    );
  }

  /// `Дата: {p0}`
  String m235(Object p0) {
    return Intl.message('Дата: $p0', name: 'm235', desc: '', args: [p0]);
  }

  /// `Что назначить на этот день`
  String get m236 {
    return Intl.message(
      'Что назначить на этот день',
      name: 'm236',
      desc: '',
      args: [],
    );
  }

  /// `Выходной — убрать смену`
  String get m237 {
    return Intl.message(
      'Выходной — убрать смену',
      name: 'm237',
      desc: '',
      args: [],
    );
  }

  /// `Начало для сотрудника`
  String get m238 {
    return Intl.message(
      'Начало для сотрудника',
      name: 'm238',
      desc: '',
      args: [],
    );
  }

  /// `Конец для сотрудника`
  String get m239 {
    return Intl.message(
      'Конец для сотрудника',
      name: 'm239',
      desc: '',
      args: [],
    );
  }

  /// `Смена и её время действуют только для этого сотрудника в выбранную дату и не меняют недельный цикл.`
  String get m240 {
    return Intl.message(
      'Смена и её время действуют только для этого сотрудника в выбранную дату и не меняют недельный цикл.',
      name: 'm240',
      desc: '',
      args: [],
    );
  }

  /// `Введите начало и конец в формате ЧЧ:ММ`
  String get m241 {
    return Intl.message(
      'Введите начало и конец в формате ЧЧ:ММ',
      name: 'm241',
      desc: '',
      args: [],
    );
  }

  /// `Смена на выбранную дату обновлена`
  String get m242 {
    return Intl.message(
      'Смена на выбранную дату обновлена',
      name: 'm242',
      desc: '',
      args: [],
    );
  }

  /// `Для даты снова действует недельный цикл`
  String get m243 {
    return Intl.message(
      'Для даты снова действует недельный цикл',
      name: 'm243',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось вернуть цикл`
  String get m244 {
    return Intl.message(
      'Не удалось вернуть цикл',
      name: 'm244',
      desc: '',
      args: [],
    );
  }

  /// `Удалить смену из графика?`
  String get m245 {
    return Intl.message(
      'Удалить смену из графика?',
      name: 'm245',
      desc: '',
      args: [],
    );
  }

  /// `{p0} будет отмечен как выходной для {p1}. Недельный цикл для остальных дат не изменится.`
  String m246(Object p0, Object p1) {
    return Intl.message(
      '$p0 будет отмечен как выходной для $p1. Недельный цикл для остальных дат не изменится.',
      name: 'm246',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Удалить смену`
  String get m247 {
    return Intl.message('Удалить смену', name: 'm247', desc: '', args: []);
  }

  /// `Смена полностью убрана из графика на {p0}`
  String m248(Object p0) {
    return Intl.message(
      'Смена полностью убрана из графика на $p0',
      name: 'm248',
      desc: '',
      args: [p0],
    );
  }

  /// `Не удалось удалить смену`
  String get m249 {
    return Intl.message(
      'Не удалось удалить смену',
      name: 'm249',
      desc: '',
      args: [],
    );
  }

  /// `Удалить дополнительную смену?`
  String get m250 {
    return Intl.message(
      'Удалить дополнительную смену?',
      name: 'm250',
      desc: '',
      args: [],
    );
  }

  /// `{p0} на {p1} будет полностью удалена из графика {p2} и из PDF.`
  String m251(Object p0, Object p1, Object p2) {
    return Intl.message(
      '$p0 на $p1 будет полностью удалена из графика $p2 и из PDF.',
      name: 'm251',
      desc: '',
      args: [p0, p1, p2],
    );
  }

  /// `Дополнительная смена удалена из графика и PDF`
  String get m252 {
    return Intl.message(
      'Дополнительная смена удалена из графика и PDF',
      name: 'm252',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось удалить дополнительную смену`
  String get m253 {
    return Intl.message(
      'Не удалось удалить дополнительную смену',
      name: 'm253',
      desc: '',
      args: [],
    );
  }

  /// `Рабочие дни недели`
  String get m257 {
    return Intl.message('Рабочие дни недели', name: 'm257', desc: '', args: []);
  }

  /// `В невыбранные дни сотруднику автоматически ставится выходной.`
  String get m258 {
    return Intl.message(
      'В невыбранные дни сотруднику автоматически ставится выходной.',
      name: 'm258',
      desc: '',
      args: [],
    );
  }

  /// `Неделя {p0}`
  String m259(Object p0) {
    return Intl.message('Неделя $p0', name: 'm259', desc: '', args: [p0]);
  }

  /// `Удалить неделю`
  String get m260 {
    return Intl.message('Удалить неделю', name: 'm260', desc: '', args: []);
  }

  /// `Добавить неделю`
  String get m261 {
    return Intl.message('Добавить неделю', name: 'm261', desc: '', args: []);
  }

  /// `Сохранить цикл`
  String get m262 {
    return Intl.message('Сохранить цикл', name: 'm262', desc: '', args: []);
  }

  /// `Недельный цикл сохранён`
  String get m263 {
    return Intl.message(
      'Недельный цикл сохранён',
      name: 'm263',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · перерыв {p1} мин · оплачивается {p2} · {p3} · {p4}`
  String m264(Object p0, Object p1, Object p2, Object p3, Object p4) {
    return Intl.message(
      '$p0 · перерыв $p1 мин · оплачивается $p2 · $p3 · $p4',
      name: 'm264',
      desc: '',
      args: [p0, p1, p2, p3, p4],
    );
  }

  /// `Дополнительная`
  String get m265 {
    return Intl.message('Дополнительная', name: 'm265', desc: '', args: []);
  }

  /// `Активна`
  String get m266 {
    return Intl.message('Активна', name: 'm266', desc: '', args: []);
  }

  /// `Отключена`
  String get m267 {
    return Intl.message('Отключена', name: 'm267', desc: '', args: []);
  }

  /// `Изменить тип смены`
  String get m268 {
    return Intl.message('Изменить тип смены', name: 'm268', desc: '', args: []);
  }

  /// `Удалить тип смены`
  String get m269 {
    return Intl.message('Удалить тип смены', name: 'm269', desc: '', args: []);
  }

  /// `Цикл ещё не назначен`
  String get m270 {
    return Intl.message(
      'Цикл ещё не назначен',
      name: 'm270',
      desc: '',
      args: [],
    );
  }

  /// `Действует с {p0} · рабочие дни: {p1} · повторяется по кругу`
  String m271(Object p0, Object p1) {
    return Intl.message(
      'Действует с $p0 · рабочие дни: $p1 · повторяется по кругу',
      name: 'm271',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Предпросмотр графика`
  String get m272 {
    return Intl.message(
      'Предпросмотр графика',
      name: 'm272',
      desc: '',
      args: [],
    );
  }

  /// `График пока не загружен`
  String get m273 {
    return Intl.message(
      'График пока не загружен',
      name: 'm273',
      desc: '',
      args: [],
    );
  }

  /// `{p0} смен · {p1} выходных · нажмите, чтобы развернуть`
  String m274(Object p0, Object p1) {
    return Intl.message(
      '$p0 смен · $p1 выходных · нажмите, чтобы развернуть',
      name: 'm274',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `За выбранный месяц смен нет.`
  String get m275 {
    return Intl.message(
      'За выбранный месяц смен нет.',
      name: 'm275',
      desc: '',
      args: [],
    );
  }

  /// `Выходной`
  String get m276 {
    return Intl.message('Выходной', name: 'm276', desc: '', args: []);
  }

  /// `Точечно убрана администратором`
  String get m277 {
    return Intl.message(
      'Точечно убрана администратором',
      name: 'm277',
      desc: '',
      args: [],
    );
  }

  /// `Точечно назначена администратором`
  String get m278 {
    return Intl.message(
      'Точечно назначена администратором',
      name: 'm278',
      desc: '',
      args: [],
    );
  }

  /// `Доп. смена: {p0}`
  String m279(Object p0) {
    return Intl.message('Доп. смена: $p0', name: 'm279', desc: '', args: [p0]);
  }

  /// `Удалить дополнительную смену`
  String get m280 {
    return Intl.message(
      'Удалить дополнительную смену',
      name: 'm280',
      desc: '',
      args: [],
    );
  }

  /// `Удалить: {p0}`
  String m281(Object p0) {
    return Intl.message('Удалить: $p0', name: 'm281', desc: '', args: [p0]);
  }

  /// `Назначить смену`
  String get m282 {
    return Intl.message('Назначить смену', name: 'm282', desc: '', args: []);
  }

  /// `Изменить или убрать смену`
  String get m283 {
    return Intl.message(
      'Изменить или убрать смену',
      name: 'm283',
      desc: '',
      args: [],
    );
  }

  /// `Полностью убрать смену из графика`
  String get m284 {
    return Intl.message(
      'Полностью убрать смену из графика',
      name: 'm284',
      desc: '',
      args: [],
    );
  }

  /// `Вернуть недельный цикл`
  String get m285 {
    return Intl.message(
      'Вернуть недельный цикл',
      name: 'm285',
      desc: '',
      args: [],
    );
  }

  /// `Водитель · фиксированная зарплата {p0} Kč/мес.`
  String m286(Object p0) {
    return Intl.message(
      'Водитель · фиксированная зарплата $p0 Kč/мес.',
      name: 'm286',
      desc: '',
      args: [p0],
    );
  }

  /// `Рабочая ставка · {p0} Kč/ч`
  String m287(Object p0) {
    return Intl.message(
      'Рабочая ставка · $p0 Kč/ч',
      name: 'm287',
      desc: '',
      args: [p0],
    );
  }

  /// `Рабочая · {p0} Kč/ч  •  Агентурная · {p1} Kč/ч`
  String m288(Object p0, Object p1) {
    return Intl.message(
      'Рабочая · $p0 Kč/ч  •  Агентурная · $p1 Kč/ч',
      name: 'm288',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `{p0} Kč рабочему`
  String m289(Object p0) {
    return Intl.message('$p0 Kč рабочему', name: 'm289', desc: '', args: [p0]);
  }

  /// `Плановый доход`
  String get m290 {
    return Intl.message('Плановый доход', name: 'm290', desc: '', args: []);
  }

  /// `{p0} смен · {p1}`
  String m291(Object p0, Object p1) {
    return Intl.message(
      '$p0 смен · $p1',
      name: 'm291',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Фиксированная сумма за выбранный период`
  String get m292 {
    return Intl.message(
      'Фиксированная сумма за выбранный период',
      name: 'm292',
      desc: '',
      args: [],
    );
  }

  /// `{p0} завершённых смен · {p1}`
  String m293(Object p0, Object p1) {
    return Intl.message(
      '$p0 завершённых смен · $p1',
      name: 'm293',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Сверхчасы рабочему`
  String get m294 {
    return Intl.message('Сверхчасы рабочему', name: 'm294', desc: '', args: []);
  }

  /// `Агентурный доход`
  String get m295 {
    return Intl.message('Агентурный доход', name: 'm295', desc: '', args: []);
  }

  /// `Факт {p0} Kč · сверхчасы {p1} Kč`
  String m296(Object p0, Object p1) {
    return Intl.message(
      'Факт $p0 Kč · сверхчасы $p1 Kč',
      name: 'm296',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Отчёт зарплаты PDF`
  String get m297 {
    return Intl.message('Отчёт зарплаты PDF', name: 'm297', desc: '', args: []);
  }

  /// `График смен PDF`
  String get m298 {
    return Intl.message('График смен PDF', name: 'm298', desc: '', args: []);
  }

  /// `Без комментария`
  String get m299 {
    return Intl.message('Без комментария', name: 'm299', desc: '', args: []);
  }

  /// `Действия со сверхчасами`
  String get m300 {
    return Intl.message(
      'Действия со сверхчасами',
      name: 'm300',
      desc: '',
      args: [],
    );
  }

  /// `Отменить сверхчасы?`
  String get m301 {
    return Intl.message(
      'Отменить сверхчасы?',
      name: 'm301',
      desc: '',
      args: [],
    );
  }

  /// `Назначение останется в истории, но перестанет учитываться в зарплате.`
  String get m302 {
    return Intl.message(
      'Назначение останется в истории, но перестанет учитываться в зарплате.',
      name: 'm302',
      desc: '',
      args: [],
    );
  }

  /// `Назад`
  String get m303 {
    return Intl.message('Назад', name: 'm303', desc: '', args: []);
  }

  /// `Отменить`
  String get m304 {
    return Intl.message('Отменить', name: 'm304', desc: '', args: []);
  }

  /// `Рабочему за сверхчасы`
  String get m305 {
    return Intl.message(
      'Рабочему за сверхчасы',
      name: 'm305',
      desc: '',
      args: [],
    );
  }

  /// `{p0} Kč/ч · {p1}`
  String m306(Object p0, Object p1) {
    return Intl.message(
      '$p0 Kč/ч · $p1',
      name: 'm306',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `{p0} Kč/ч · только для администратора`
  String m307(Object p0) {
    return Intl.message(
      '$p0 Kč/ч · только для администратора',
      name: 'm307',
      desc: '',
      args: [p0],
    );
  }

  /// `Сначала создайте активного рабочего`
  String get m308 {
    return Intl.message(
      'Сначала создайте активного рабочего',
      name: 'm308',
      desc: '',
      args: [],
    );
  }

  /// `Назначить сверхчасы`
  String get m309 {
    return Intl.message(
      'Назначить сверхчасы',
      name: 'm309',
      desc: '',
      args: [],
    );
  }

  /// `Изменить сверхчасы`
  String get m310 {
    return Intl.message('Изменить сверхчасы', name: 'm310', desc: '', args: []);
  }

  /// `Сверхчасы, минут`
  String get m311 {
    return Intl.message('Сверхчасы, минут', name: 'm311', desc: '', args: []);
  }

  /// `От 1 до 720 минут за одно назначение`
  String get m312 {
    return Intl.message(
      'От 1 до 720 минут за одно назначение',
      name: 'm312',
      desc: '',
      args: [],
    );
  }

  /// `Введите целое число от 1 до 720`
  String get m313 {
    return Intl.message(
      'Введите целое число от 1 до 720',
      name: 'm313',
      desc: '',
      args: [],
    );
  }

  /// `Комментарий (необязательно)`
  String get m314 {
    return Intl.message(
      'Комментарий (необязательно)',
      name: 'm314',
      desc: '',
      args: [],
    );
  }

  /// `Тип смены создан`
  String get m315 {
    return Intl.message('Тип смены создан', name: 'm315', desc: '', args: []);
  }

  /// `Тип смены обновлён`
  String get m316 {
    return Intl.message('Тип смены обновлён', name: 'm316', desc: '', args: []);
  }

  /// `Введите название`
  String get m317 {
    return Intl.message('Введите название', name: 'm317', desc: '', args: []);
  }

  /// `Код (латиницей)`
  String get m318 {
    return Intl.message('Код (латиницей)', name: 'm318', desc: '', args: []);
  }

  /// `Например: morning_a`
  String get m319 {
    return Intl.message(
      'Например: morning_a',
      name: 'm319',
      desc: '',
      args: [],
    );
  }

  /// `Начало HH:MM`
  String get m320 {
    return Intl.message('Начало HH:MM', name: 'm320', desc: '', args: []);
  }

  /// `Неверное время`
  String get m321 {
    return Intl.message('Неверное время', name: 'm321', desc: '', args: []);
  }

  /// `Конец HH:MM`
  String get m322 {
    return Intl.message('Конец HH:MM', name: 'm322', desc: '', args: []);
  }

  /// `Агентурная ставка для этой смены`
  String get m323 {
    return Intl.message(
      'Агентурная ставка для этой смены',
      name: 'm323',
      desc: '',
      args: [],
    );
  }

  /// `Пусто — ставка сотрудника. Видно только администратору.`
  String get m324 {
    return Intl.message(
      'Пусто — ставка сотрудника. Видно только администратору.',
      name: 'm324',
      desc: '',
      args: [],
    );
  }

  /// `Введите корректную сумму`
  String get m325 {
    return Intl.message(
      'Введите корректную сумму',
      name: 'm325',
      desc: '',
      args: [],
    );
  }

  /// `Доплата к агентурной ставке`
  String get m326 {
    return Intl.message(
      'Доплата к агентурной ставке',
      name: 'm326',
      desc: '',
      args: [],
    );
  }

  /// `Добавляется за каждый оплачиваемый час смены`
  String get m327 {
    return Intl.message(
      'Добавляется за каждый оплачиваемый час смены',
      name: 'm327',
      desc: '',
      args: [],
    );
  }

  /// `Обеденный перерыв`
  String get m328 {
    return Intl.message('Обеденный перерыв', name: 'm328', desc: '', args: []);
  }

  /// `Неоплачиваемое время вычитается из длительности смены`
  String get m329 {
    return Intl.message(
      'Неоплачиваемое время вычитается из длительности смены',
      name: 'm329',
      desc: '',
      args: [],
    );
  }

  /// `мин`
  String get m330 {
    return Intl.message('мин', name: 'm330', desc: '', args: []);
  }

  /// `Введите целое число от 0`
  String get m331 {
    return Intl.message(
      'Введите целое число от 0',
      name: 'm331',
      desc: '',
      args: [],
    );
  }

  /// `Перерыв должен быть короче смены`
  String get m332 {
    return Intl.message(
      'Перерыв должен быть короче смены',
      name: 'm332',
      desc: '',
      args: [],
    );
  }

  /// `Рабочие дни смены`
  String get m333 {
    return Intl.message('Рабочие дни смены', name: 'm333', desc: '', args: []);
  }

  /// `В остальные дни этот тип смены не назначается.`
  String get m334 {
    return Intl.message(
      'В остальные дни этот тип смены не назначается.',
      name: 'm334',
      desc: '',
      args: [],
    );
  }

  /// `Для всех мест работы`
  String get m335 {
    return Intl.message(
      'Для всех мест работы',
      name: 'm335',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительная смена`
  String get m336 {
    return Intl.message(
      'Дополнительная смена',
      name: 'm336',
      desc: '',
      args: [],
    );
  }

  /// `Рабочие смогут отправлять заявку на этот тип`
  String get m337 {
    return Intl.message(
      'Рабочие смогут отправлять заявку на этот тип',
      name: 'm337',
      desc: '',
      args: [],
    );
  }

  /// `Тип активен`
  String get m338 {
    return Intl.message('Тип активен', name: 'm338', desc: '', args: []);
  }

  /// `январь`
  String get m339 {
    return Intl.message('январь', name: 'm339', desc: '', args: []);
  }

  /// `февраль`
  String get m340 {
    return Intl.message('февраль', name: 'm340', desc: '', args: []);
  }

  /// `март`
  String get m341 {
    return Intl.message('март', name: 'm341', desc: '', args: []);
  }

  /// `апрель`
  String get m342 {
    return Intl.message('апрель', name: 'm342', desc: '', args: []);
  }

  /// `май`
  String get m343 {
    return Intl.message('май', name: 'm343', desc: '', args: []);
  }

  /// `июнь`
  String get m344 {
    return Intl.message('июнь', name: 'm344', desc: '', args: []);
  }

  /// `июль`
  String get m345 {
    return Intl.message('июль', name: 'm345', desc: '', args: []);
  }

  /// `август`
  String get m346 {
    return Intl.message('август', name: 'm346', desc: '', args: []);
  }

  /// `сентябрь`
  String get m347 {
    return Intl.message('сентябрь', name: 'm347', desc: '', args: []);
  }

  /// `октябрь`
  String get m348 {
    return Intl.message('октябрь', name: 'm348', desc: '', args: []);
  }

  /// `ноябрь`
  String get m349 {
    return Intl.message('ноябрь', name: 'm349', desc: '', args: []);
  }

  /// `декабрь`
  String get m350 {
    return Intl.message('декабрь', name: 'm350', desc: '', args: []);
  }

  /// `Пн`
  String get m351 {
    return Intl.message('Пн', name: 'm351', desc: '', args: []);
  }

  /// `Вт`
  String get m352 {
    return Intl.message('Вт', name: 'm352', desc: '', args: []);
  }

  /// `Ср`
  String get m353 {
    return Intl.message('Ср', name: 'm353', desc: '', args: []);
  }

  /// `Чт`
  String get m354 {
    return Intl.message('Чт', name: 'm354', desc: '', args: []);
  }

  /// `Пт`
  String get m355 {
    return Intl.message('Пт', name: 'm355', desc: '', args: []);
  }

  /// `Сб`
  String get m356 {
    return Intl.message('Сб', name: 'm356', desc: '', args: []);
  }

  /// `Вс`
  String get m357 {
    return Intl.message('Вс', name: 'm357', desc: '', args: []);
  }

  /// `Карта водителей`
  String get m358 {
    return Intl.message('Карта водителей', name: 'm358', desc: '', args: []);
  }

  /// `Текущие положения водителей, которые начали рабочий день и разрешили показ геолокации`
  String get m359 {
    return Intl.message(
      'Текущие положения водителей, которые начали рабочий день и разрешили показ геолокации',
      name: 'm359',
      desc: '',
      args: [],
    );
  }

  /// `Автобус добавлен`
  String get m360 {
    return Intl.message('Автобус добавлен', name: 'm360', desc: '', args: []);
  }

  /// `Автобус обновлён`
  String get m361 {
    return Intl.message('Автобус обновлён', name: 'm361', desc: '', args: []);
  }

  /// `Деактивировать автобус?`
  String get m362 {
    return Intl.message(
      'Деактивировать автобус?',
      name: 'm362',
      desc: '',
      args: [],
    );
  }

  /// `{p0} исчезнет из новых назначений. История рейсов сохранится.`
  String m363(Object p0) {
    return Intl.message(
      '$p0 исчезнет из новых назначений. История рейсов сохранится.',
      name: 'm363',
      desc: '',
      args: [p0],
    );
  }

  /// `Деактивировать`
  String get m364 {
    return Intl.message('Деактивировать', name: 'm364', desc: '', args: []);
  }

  /// `Автобус деактивирован`
  String get m365 {
    return Intl.message(
      'Автобус деактивирован',
      name: 'm365',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось деактивировать автобус`
  String get m366 {
    return Intl.message(
      'Не удалось деактивировать автобус',
      name: 'm366',
      desc: '',
      args: [],
    );
  }

  /// `Рейс назначен`
  String get m367 {
    return Intl.message('Рейс назначен', name: 'm367', desc: '', args: []);
  }

  /// `Рейс обновлён`
  String get m368 {
    return Intl.message('Рейс обновлён', name: 'm368', desc: '', args: []);
  }

  /// `Отменить рейс?`
  String get m369 {
    return Intl.message('Отменить рейс?', name: 'm369', desc: '', args: []);
  }

  /// `{p0} · {p1}. Рейс останется в истории со статусом «Отменён».`
  String m370(Object p0, Object p1) {
    return Intl.message(
      '$p0 · $p1. Рейс останется в истории со статусом «Отменён».',
      name: 'm370',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Отменить рейс`
  String get m371 {
    return Intl.message('Отменить рейс', name: 'm371', desc: '', args: []);
  }

  /// `Рейс отменён`
  String get m372 {
    return Intl.message('Рейс отменён', name: 'm372', desc: '', args: []);
  }

  /// `Не удалось отменить рейс`
  String get m373 {
    return Intl.message(
      'Не удалось отменить рейс',
      name: 'm373',
      desc: '',
      args: [],
    );
  }

  /// `Транспорт и рейсы`
  String get m374 {
    return Intl.message('Транспорт и рейсы', name: 'm374', desc: '', args: []);
  }

  /// `Автобусы, водители и запланированные выезды`
  String get m375 {
    return Intl.message(
      'Автобусы, водители и запланированные выезды',
      name: 'm375',
      desc: '',
      args: [],
    );
  }

  /// `Обновить транспорт`
  String get m376 {
    return Intl.message('Обновить транспорт', name: 'm376', desc: '', args: []);
  }

  /// `Автобусов`
  String get m377 {
    return Intl.message('Автобусов', name: 'm377', desc: '', args: []);
  }

  /// `Рейсы`
  String get m378 {
    return Intl.message('Рейсы', name: 'm378', desc: '', args: []);
  }

  /// `Автобусы`
  String get m379 {
    return Intl.message('Автобусы', name: 'm379', desc: '', args: []);
  }

  /// `Деактивация сохраняет историю назначений`
  String get m380 {
    return Intl.message(
      'Деактивация сохраняет историю назначений',
      name: 'm380',
      desc: '',
      args: [],
    );
  }

  /// `Добавить автобус`
  String get m381 {
    return Intl.message('Добавить автобус', name: 'm381', desc: '', args: []);
  }

  /// `Автобусов пока нет`
  String get m382 {
    return Intl.message('Автобусов пока нет', name: 'm382', desc: '', args: []);
  }

  /// `Добавьте автобус, чтобы назначать его на рейсы.`
  String get m383 {
    return Intl.message(
      'Добавьте автобус, чтобы назначать его на рейсы.',
      name: 'm383',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы водителей`
  String get m384 {
    return Intl.message('Рейсы водителей', name: 'm384', desc: '', args: []);
  }

  /// `Можно назначить несколько рейсов за день, но не на одно время`
  String get m385 {
    return Intl.message(
      'Можно назначить несколько рейсов за день, но не на одно время',
      name: 'm385',
      desc: '',
      args: [],
    );
  }

  /// `Назначить рейс`
  String get m386 {
    return Intl.message('Назначить рейс', name: 'm386', desc: '', args: []);
  }

  /// `Рейсов на ближайший период нет`
  String get m387 {
    return Intl.message(
      'Рейсов на ближайший период нет',
      name: 'm387',
      desc: '',
      args: [],
    );
  }

  /// `Выберите водителя и автобус для создания рейса.`
  String get m388 {
    return Intl.message(
      'Выберите водителя и автобус для создания рейса.',
      name: 'm388',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · {p1} · {p2} мест`
  String m389(Object p0, Object p1, Object p2) {
    return Intl.message(
      '$p0 · $p1 · $p2 мест',
      name: 'm389',
      desc: '',
      args: [p0, p1, p2],
    );
  }

  /// `Неактивен`
  String get m390 {
    return Intl.message('Неактивен', name: 'm390', desc: '', args: []);
  }

  /// `Изменить автобус`
  String get m391 {
    return Intl.message('Изменить автобус', name: 'm391', desc: '', args: []);
  }

  /// `Деактивировать автобус`
  String get m392 {
    return Intl.message(
      'Деактивировать автобус',
      name: 'm392',
      desc: '',
      args: [],
    );
  }

  /// `Изменить рейс`
  String get m393 {
    return Intl.message('Изменить рейс', name: 'm393', desc: '', args: []);
  }

  /// `Не удалось сохранить автобус`
  String get m394 {
    return Intl.message(
      'Не удалось сохранить автобус',
      name: 'm394',
      desc: '',
      args: [],
    );
  }

  /// `Новый автобус`
  String get m395 {
    return Intl.message('Новый автобус', name: 'm395', desc: '', args: []);
  }

  /// `Название автобуса`
  String get m396 {
    return Intl.message('Название автобуса', name: 'm396', desc: '', args: []);
  }

  /// `Введите название (минимум 2 символа)`
  String get m397 {
    return Intl.message(
      'Введите название (минимум 2 символа)',
      name: 'm397',
      desc: '',
      args: [],
    );
  }

  /// `Госномер`
  String get m398 {
    return Intl.message('Госномер', name: 'm398', desc: '', args: []);
  }

  /// `Введите госномер`
  String get m399 {
    return Intl.message('Введите госномер', name: 'm399', desc: '', args: []);
  }

  /// `Тип транспорта`
  String get m400 {
    return Intl.message('Тип транспорта', name: 'm400', desc: '', args: []);
  }

  /// `Например: bus`
  String get m401 {
    return Intl.message('Например: bus', name: 'm401', desc: '', args: []);
  }

  /// `Количество мест`
  String get m402 {
    return Intl.message('Количество мест', name: 'm402', desc: '', args: []);
  }

  /// `От 1 до 500 мест`
  String get m403 {
    return Intl.message('От 1 до 500 мест', name: 'm403', desc: '', args: []);
  }

  /// `Активен для новых назначений`
  String get m404 {
    return Intl.message(
      'Активен для новых назначений',
      name: 'm404',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить рейс`
  String get m405 {
    return Intl.message(
      'Не удалось сохранить рейс',
      name: 'm405',
      desc: '',
      args: [],
    );
  }

  /// `Выберите маршрут`
  String get m406 {
    return Intl.message('Выберите маршрут', name: 'm406', desc: '', args: []);
  }

  /// `Выберите водителя`
  String get m407 {
    return Intl.message('Выберите водителя', name: 'm407', desc: '', args: []);
  }

  /// `Сначала добавьте активный аккаунт с ролью «Водитель»`
  String get m408 {
    return Intl.message(
      'Сначала добавьте активный аккаунт с ролью «Водитель»',
      name: 'm408',
      desc: '',
      args: [],
    );
  }

  /// `Автобус`
  String get m409 {
    return Intl.message('Автобус', name: 'm409', desc: '', args: []);
  }

  /// `Выберите автобус`
  String get m410 {
    return Intl.message('Выберите автобус', name: 'm410', desc: '', args: []);
  }

  /// `Смена пассажиров`
  String get m411 {
    return Intl.message('Смена пассажиров', name: 'm411', desc: '', args: []);
  }

  /// `Без привязки к смене`
  String get m412 {
    return Intl.message(
      'Без привязки к смене',
      name: 'm412',
      desc: '',
      args: [],
    );
  }

  /// `Задание водителю`
  String get m413 {
    return Intl.message('Задание водителю', name: 'm413', desc: '', args: []);
  }

  /// `Привезти к началу смены`
  String get m414 {
    return Intl.message(
      'Привезти к началу смены',
      name: 'm414',
      desc: '',
      args: [],
    );
  }

  /// `Забрать после смены`
  String get m415 {
    return Intl.message(
      'Забрать после смены',
      name: 'm415',
      desc: '',
      args: [],
    );
  }

  /// `Дата начала смены: {p0}`
  String m416(Object p0) {
    return Intl.message(
      'Дата начала смены: $p0',
      name: 'm416',
      desc: '',
      args: [p0],
    );
  }

  /// `Пассажиры определяются по графику работников. Ниже можно уточнить дату и время выезда.`
  String get m417 {
    return Intl.message(
      'Пассажиры определяются по графику работников. Ниже можно уточнить дату и время выезда.',
      name: 'm417',
      desc: '',
      args: [],
    );
  }

  /// `Статус рейса`
  String get m418 {
    return Intl.message('Статус рейса', name: 'm418', desc: '', args: []);
  }

  /// `Уведомления`
  String get m419 {
    return Intl.message('Уведомления', name: 'm419', desc: '', args: []);
  }

  /// `Новых уведомлений нет`
  String get m420 {
    return Intl.message(
      'Новых уведомлений нет',
      name: 'm420',
      desc: '',
      args: [],
    );
  }

  /// `Рабочий режим`
  String get m421 {
    return Intl.message('Рабочий режим', name: 'm421', desc: '', args: []);
  }

  /// `Выберите одну фотографию`
  String get m422 {
    return Intl.message(
      'Выберите одну фотографию',
      name: 'm422',
      desc: '',
      args: [],
    );
  }

  /// `Выберите JPEG, PNG или WebP`
  String get m423 {
    return Intl.message(
      'Выберите JPEG, PNG или WebP',
      name: 'm423',
      desc: '',
      args: [],
    );
  }

  /// `Фотография должна быть размером до 5 МБ`
  String get m424 {
    return Intl.message(
      'Фотография должна быть размером до 5 МБ',
      name: 'm424',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось обновить фотографию`
  String get m425 {
    return Intl.message(
      'Не удалось обновить фотографию',
      name: 'm425',
      desc: '',
      args: [],
    );
  }

  /// `Фотография профиля обновлена`
  String get m426 {
    return Intl.message(
      'Фотография профиля обновлена',
      name: 'm426',
      desc: '',
      args: [],
    );
  }

  /// `Фотография обновлена, но её не удалось загрузить`
  String get m427 {
    return Intl.message(
      'Фотография обновлена, но её не удалось загрузить',
      name: 'm427',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось удалить фотографию`
  String get m428 {
    return Intl.message(
      'Не удалось удалить фотографию',
      name: 'm428',
      desc: '',
      args: [],
    );
  }

  /// `Фотография профиля удалена`
  String get m429 {
    return Intl.message(
      'Фотография профиля удалена',
      name: 'm429',
      desc: '',
      args: [],
    );
  }

  /// `JPEG, PNG или WebP · до 5 МБ`
  String get m430 {
    return Intl.message(
      'JPEG, PNG или WebP · до 5 МБ',
      name: 'm430',
      desc: '',
      args: [],
    );
  }

  /// `Изменить фотографию`
  String get m431 {
    return Intl.message(
      'Изменить фотографию',
      name: 'm431',
      desc: '',
      args: [],
    );
  }

  /// `Загрузить фотографию`
  String get m432 {
    return Intl.message(
      'Загрузить фотографию',
      name: 'm432',
      desc: '',
      args: [],
    );
  }

  /// `Удалить фотографию`
  String get m433 {
    return Intl.message('Удалить фотографию', name: 'm433', desc: '', args: []);
  }

  /// `Изменить фото`
  String get m434 {
    return Intl.message('Изменить фото', name: 'm434', desc: '', args: []);
  }

  /// `Загрузить фото`
  String get m435 {
    return Intl.message('Загрузить фото', name: 'm435', desc: '', args: []);
  }

  /// `Водители на карте`
  String get m436 {
    return Intl.message('Водители на карте', name: 'm436', desc: '', args: []);
  }

  /// `Показываются только водители, которые включили передачу геолокации во время рабочего дня.`
  String get m437 {
    return Intl.message(
      'Показываются только водители, которые включили передачу геолокации во время рабочего дня.',
      name: 'm437',
      desc: '',
      args: [],
    );
  }

  /// `Все водители`
  String get m438 {
    return Intl.message('Все водители', name: 'm438', desc: '', args: []);
  }

  /// `Обновить положения`
  String get m439 {
    return Intl.message('Обновить положения', name: 'm439', desc: '', args: []);
  }

  /// `Сейчас нет активных водителей`
  String get m440 {
    return Intl.message(
      'Сейчас нет активных водителей',
      name: 'm440',
      desc: '',
      args: [],
    );
  }

  /// `Метка появится, когда водитель начнёт рабочий день и включит передачу геолокации.`
  String get m441 {
    return Intl.message(
      'Метка появится, когда водитель начнёт рабочий день и включит передачу геолокации.',
      name: 'm441',
      desc: '',
      args: [],
    );
  }

  /// `время неизвестно`
  String get m442 {
    return Intl.message('время неизвестно', name: 'm442', desc: '', args: []);
  }

  /// `сейчас`
  String get m443 {
    return Intl.message('сейчас', name: 'm443', desc: '', args: []);
  }

  /// `{p0} сек. назад`
  String m444(Object p0) {
    return Intl.message('$p0 сек. назад', name: 'm444', desc: '', args: [p0]);
  }

  /// `{p0} мин. назад`
  String m445(Object p0) {
    return Intl.message('$p0 мин. назад', name: 'm445', desc: '', args: [p0]);
  }

  /// `BC — геолокация включена`
  String get m446 {
    return Intl.message(
      'BC — геолокация включена',
      name: 'm446',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудники видят положение автобуса во время рабочего дня.`
  String get m447 {
    return Intl.message(
      'Сотрудники видят положение автобуса во время рабочего дня.',
      name: 'm447',
      desc: '',
      args: [],
    );
  }

  /// `Геолокация водителя`
  String get m448 {
    return Intl.message(
      'Геолокация водителя',
      name: 'm448',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось отключить геолокацию`
  String get m449 {
    return Intl.message(
      'Не удалось отключить геолокацию',
      name: 'm449',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось включить геолокацию`
  String get m450 {
    return Intl.message(
      'Не удалось включить геолокацию',
      name: 'm450',
      desc: '',
      args: [],
    );
  }

  /// `На устройстве выключена геолокация.`
  String get m451 {
    return Intl.message(
      'На устройстве выключена геолокация.',
      name: 'm451',
      desc: '',
      args: [],
    );
  }

  /// `Доступ к геолокации запрещён в настройках приложения.`
  String get m452 {
    return Intl.message(
      'Доступ к геолокации запрещён в настройках приложения.',
      name: 'm452',
      desc: '',
      args: [],
    );
  }

  /// `Без разрешения геолокацию водителя нельзя показывать.`
  String get m453 {
    return Intl.message(
      'Без разрешения геолокацию водителя нельзя показывать.',
      name: 'm453',
      desc: '',
      args: [],
    );
  }

  /// `Для показа автобуса при заблокированном экране разрешите доступ к геолокации «Всегда».`
  String get m454 {
    return Intl.message(
      'Для показа автобуса при заблокированном экране разрешите доступ к геолокации «Всегда».',
      name: 'm454',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось отправить геолокацию`
  String get m455 {
    return Intl.message(
      'Не удалось отправить геолокацию',
      name: 'm455',
      desc: '',
      args: [],
    );
  }

  /// `Геолокация устройства была выключена.`
  String get m456 {
    return Intl.message(
      'Геолокация устройства была выключена.',
      name: 'm456',
      desc: '',
      args: [],
    );
  }

  /// `Приложение потеряло разрешение на геолокацию.`
  String get m457 {
    return Intl.message(
      'Приложение потеряло разрешение на геолокацию.',
      name: 'm457',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось получить координаты устройства.`
  String get m458 {
    return Intl.message(
      'Не удалось получить координаты устройства.',
      name: 'm458',
      desc: '',
      args: [],
    );
  }

  /// `Настройки`
  String get m459 {
    return Intl.message('Настройки', name: 'm459', desc: '', args: []);
  }

  /// `Геолокация видна`
  String get m460 {
    return Intl.message('Геолокация видна', name: 'm460', desc: '', args: []);
  }

  /// `Показывать геолокацию`
  String get m461 {
    return Intl.message(
      'Показывать геолокацию',
      name: 'm461',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить задания`
  String get m462 {
    return Intl.message(
      'Не удалось загрузить задания',
      name: 'm462',
      desc: '',
      args: [],
    );
  }

  /// `Задания по сменам`
  String get m463 {
    return Intl.message('Задания по сменам', name: 'm463', desc: '', args: []);
  }

  /// `Обновить`
  String get m464 {
    return Intl.message('Обновить', name: 'm464', desc: '', args: []);
  }

  /// `На эту дату задания не назначены`
  String get m465 {
    return Intl.message(
      'На эту дату задания не назначены',
      name: 'm465',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · {p1}\nПассажиров: {p2}`
  String m468(Object p0, Object p1, Object p2) {
    return Intl.message(
      '$p0 · $p1\nПассажиров: $p2',
      name: 'm468',
      desc: '',
      args: [p0, p1, p2],
    );
  }

  /// `Нет работников с этой сменой на выбранную дату`
  String get m469 {
    return Intl.message(
      'Нет работников с этой сменой на выбранную дату',
      name: 'm469',
      desc: '',
      args: [],
    );
  }

  /// `Ваша работа —\nв одном приложении`
  String get m470 {
    return Intl.message(
      'Ваша работа —\nв одном приложении',
      name: 'm470',
      desc: '',
      args: [],
    );
  }

  /// `Смены, довоз, маршруты и команда BC — всегда под рукой.`
  String get m471 {
    return Intl.message(
      'Смены, довоз, маршруты и команда BC — всегда под рукой.',
      name: 'm471',
      desc: '',
      args: [],
    );
  }

  /// `Актуальный график и доход`
  String get m472 {
    return Intl.message(
      'Актуальный график и доход',
      name: 'm472',
      desc: '',
      args: [],
    );
  }

  /// `Довоз и маршруты в реальном времени`
  String get m473 {
    return Intl.message(
      'Довоз и маршруты в реальном времени',
      name: 'm473',
      desc: '',
      args: [],
    );
  }

  /// `Войдите в рабочий аккаунт BC`
  String get m474 {
    return Intl.message(
      'Войдите в рабочий аккаунт BC',
      name: 'm474',
      desc: '',
      args: [],
    );
  }

  /// `например, ivan.novak`
  String get m475 {
    return Intl.message(
      'например, ivan.novak',
      name: 'm475',
      desc: '',
      args: [],
    );
  }

  /// `Введите логин`
  String get m476 {
    return Intl.message('Введите логин', name: 'm476', desc: '', args: []);
  }

  /// `Введите пароль`
  String get m477 {
    return Intl.message('Введите пароль', name: 'm477', desc: '', args: []);
  }

  /// `Режим предпросмотра · данные администратора уже заполнены`
  String get m478 {
    return Intl.message(
      'Режим предпросмотра · данные администратора уже заполнены',
      name: 'm478',
      desc: '',
      args: [],
    );
  }

  /// `Светлая тема`
  String get m479 {
    return Intl.message('Светлая тема', name: 'm479', desc: '', args: []);
  }

  /// `Тёмная тема`
  String get m480 {
    return Intl.message('Тёмная тема', name: 'm480', desc: '', args: []);
  }

  /// `Добро пожаловать, {p0}`
  String m481(Object p0) {
    return Intl.message(
      'Добро пожаловать, $p0',
      name: 'm481',
      desc: '',
      args: [p0],
    );
  }

  /// `Администратор должен назначить место работы перед заявкой на смену`
  String get m482 {
    return Intl.message(
      'Администратор должен назначить место работы перед заявкой на смену',
      name: 'm482',
      desc: '',
      args: [],
    );
  }

  /// `Доп. смена`
  String get m483 {
    return Intl.message('Доп. смена', name: 'm483', desc: '', args: []);
  }

  /// `Начислено за завершённые смены`
  String get m486 {
    return Intl.message(
      'Начислено за завершённые смены',
      name: 'm486',
      desc: '',
      args: [],
    );
  }

  /// `Администратор не указал первый выход на работу`
  String get m487 {
    return Intl.message(
      'Администратор не указал первый выход на работу',
      name: 'm487',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · {p1} завершённых смен · {p2}`
  String m488(Object p0, Object p1, Object p2) {
    return Intl.message(
      '$p0 · $p1 завершённых смен · $p2',
      name: 'm488',
      desc: '',
      args: [p0, p1, p2],
    );
  }

  /// `Сверхчасы за месяц`
  String get m489 {
    return Intl.message('Сверхчасы за месяц', name: 'm489', desc: '', args: []);
  }

  /// `Жильё за месяц`
  String get m490 {
    return Intl.message('Жильё за месяц', name: 'm490', desc: '', args: []);
  }

  /// `Ежемесячная сумма, назначенная администратором`
  String get m491 {
    return Intl.message(
      'Ежемесячная сумма, назначенная администратором',
      name: 'm491',
      desc: '',
      args: [],
    );
  }

  /// `Автобус на вашей остановке`
  String get m492 {
    return Intl.message(
      'Автобус на вашей остановке',
      name: 'm492',
      desc: '',
      args: [],
    );
  }

  /// `Остановка не назначена`
  String get m493 {
    return Intl.message(
      'Остановка не назначена',
      name: 'm493',
      desc: '',
      args: [],
    );
  }

  /// `На вашей смене`
  String get m494 {
    return Intl.message('На вашей смене', name: 'm494', desc: '', args: []);
  }

  /// `Справочник обновляется`
  String get m495 {
    return Intl.message(
      'Справочник обновляется',
      name: 'm495',
      desc: '',
      args: [],
    );
  }

  /// `Контакты коллег доступны в разделе «Команда»`
  String get m496 {
    return Intl.message(
      'Контакты коллег доступны в разделе «Команда»',
      name: 'm496',
      desc: '',
      args: [],
    );
  }

  /// `Сегодня`
  String get m497 {
    return Intl.message('Сегодня', name: 'm497', desc: '', args: []);
  }

  /// `Заявка ожидает решения: {p0}`
  String m498(Object p0) {
    return Intl.message(
      'Заявка ожидает решения: $p0',
      name: 'm498',
      desc: '',
      args: [p0],
    );
  }

  /// `На рассмотрении`
  String get m499 {
    return Intl.message('На рассмотрении', name: 'm499', desc: '', args: []);
  }

  /// `Сегодня выходной`
  String get m500 {
    return Intl.message('Сегодня выходной', name: 'm500', desc: '', args: []);
  }

  /// `Смена завершена`
  String get m501 {
    return Intl.message('Смена завершена', name: 'm501', desc: '', args: []);
  }

  /// `Смена идёт`
  String get m502 {
    return Intl.message('Смена идёт', name: 'm502', desc: '', args: []);
  }

  /// `До начала {p0} ч`
  String m503(Object p0) {
    return Intl.message('До начала $p0 ч', name: 'm503', desc: '', args: [p0]);
  }

  /// `Следующая смена пока не назначена`
  String get m504 {
    return Intl.message(
      'Следующая смена пока не назначена',
      name: 'm504',
      desc: '',
      args: [],
    );
  }

  /// `Следующая: {p0} · {p1}`
  String m505(Object p0, Object p1) {
    return Intl.message(
      'Следующая: $p0 · $p1',
      name: 'm505',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Смена не назначена`
  String get m506 {
    return Intl.message('Смена не назначена', name: 'm506', desc: '', args: []);
  }

  /// `Место работы не назначено`
  String get m507 {
    return Intl.message(
      'Место работы не назначено',
      name: 'm507',
      desc: '',
      args: [],
    );
  }

  /// `Обед {p0} мин · оплачивается {p1}`
  String m508(Object p0, Object p1) {
    return Intl.message(
      'Обед $p0 мин · оплачивается $p1',
      name: 'm508',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Ваш довоз`
  String get m509 {
    return Intl.message('Ваш довоз', name: 'm509', desc: '', args: []);
  }

  /// `По графику`
  String get m510 {
    return Intl.message('По графику', name: 'm510', desc: '', args: []);
  }

  /// `Не назначен`
  String get m511 {
    return Intl.message('Не назначен', name: 'm511', desc: '', args: []);
  }

  /// `Ваша остановка`
  String get m512 {
    return Intl.message('Ваша остановка', name: 'm512', desc: '', args: []);
  }

  /// `Ещё не назначена`
  String get m513 {
    return Intl.message('Ещё не назначена', name: 'm513', desc: '', args: []);
  }

  /// `Ещё не назначен`
  String get m515 {
    return Intl.message('Ещё не назначен', name: 'm515', desc: '', args: []);
  }

  /// `С вами на смене`
  String get m516 {
    return Intl.message('С вами на смене', name: 'm516', desc: '', args: []);
  }

  /// `Сотрудники этой смены пока не найдены.`
  String get m517 {
    return Intl.message(
      'Сотрудники этой смены пока не найдены.',
      name: 'm517',
      desc: '',
      args: [],
    );
  }

  /// `Довоз и водители`
  String get m518 {
    return Intl.message('Довоз и водители', name: 'm518', desc: '', args: []);
  }

  /// `Рейс ещё не назначен`
  String get m519 {
    return Intl.message(
      'Рейс ещё не назначен',
      name: 'm519',
      desc: '',
      args: [],
    );
  }

  /// `Назначенная остановка пока недоступна в опубликованных маршрутах`
  String get m520 {
    return Intl.message(
      'Назначенная остановка пока недоступна в опубликованных маршрутах',
      name: 'm520',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · плановый старт {p1}`
  String m521(Object p0, Object p1) {
    return Intl.message(
      '$p0 · плановый старт $p1',
      name: 'm521',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Нет расписания`
  String get m522 {
    return Intl.message('Нет расписания', name: 'm522', desc: '', args: []);
  }

  /// `Расписание довоза`
  String get m523 {
    return Intl.message('Расписание довоза', name: 'm523', desc: '', args: []);
  }

  /// `Плановое время и адреса остановок`
  String get m524 {
    return Intl.message(
      'Плановое время и адреса остановок',
      name: 'm524',
      desc: '',
      args: [],
    );
  }

  /// `Расписание довоза пока недоступно`
  String get m525 {
    return Intl.message(
      'Расписание довоза пока недоступно',
      name: 'm525',
      desc: '',
      args: [],
    );
  }

  /// `Оно появится после назначения вашей остановки администратором.`
  String get m526 {
    return Intl.message(
      'Оно появится после назначения вашей остановки администратором.',
      name: 'm526',
      desc: '',
      args: [],
    );
  }

  /// `Плановый старт`
  String get m527 {
    return Intl.message('Плановый старт', name: 'm527', desc: '', args: []);
  }

  /// `Не назначена`
  String get m528 {
    return Intl.message('Не назначена', name: 'm528', desc: '', args: []);
  }

  /// `Ваша остановка: {p0}`
  String m529(Object p0) {
    return Intl.message(
      'Ваша остановка: $p0',
      name: 'm529',
      desc: '',
      args: [p0],
    );
  }

  /// `Остановки маршрута {p0}`
  String m530(Object p0) {
    return Intl.message(
      'Остановки маршрута $p0',
      name: 'm530',
      desc: '',
      args: [p0],
    );
  }

  /// `Остановки ещё не добавлены`
  String get m531 {
    return Intl.message(
      'Остановки ещё не добавлены',
      name: 'm531',
      desc: '',
      args: [],
    );
  }

  /// `Автобус: {p0}`
  String m532(Object p0) {
    return Intl.message('Автобус: $p0', name: 'm532', desc: '', args: [p0]);
  }

  /// `Водитель: {p0} · выезд {p1}`
  String m533(Object p0, Object p1) {
    return Intl.message(
      'Водитель: $p0 · выезд $p1',
      name: 'm533',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Ваша`
  String get m534 {
    return Intl.message('Ваша', name: 'm534', desc: '', args: []);
  }

  /// `Не удалось обновить сессию геолокации`
  String get m535 {
    return Intl.message(
      'Не удалось обновить сессию геолокации',
      name: 'm535',
      desc: '',
      args: [],
    );
  }

  /// `Сессия геолокации завершена`
  String get m536 {
    return Intl.message(
      'Сессия геолокации завершена',
      name: 'm536',
      desc: '',
      args: [],
    );
  }

  /// `Можно включить передачу геолокации`
  String get m537 {
    return Intl.message(
      'Можно включить передачу геолокации',
      name: 'm537',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут не назначен`
  String get m538 {
    return Intl.message(
      'Маршрут не назначен',
      name: 'm538',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут {p0}`
  String m539(Object p0) {
    return Intl.message('Маршрут $p0', name: 'm539', desc: '', args: [p0]);
  }

  /// `место работы не указано`
  String get m541 {
    return Intl.message(
      'место работы не указано',
      name: 'm541',
      desc: '',
      args: [],
    );
  }

  /// `Геолокация доступна`
  String get m542 {
    return Intl.message(
      'Геолокация доступна',
      name: 'm542',
      desc: '',
      args: [],
    );
  }

  /// `День не начат`
  String get m543 {
    return Intl.message('День не начат', name: 'm543', desc: '', args: []);
  }

  /// `Завершить день`
  String get m544 {
    return Intl.message('Завершить день', name: 'm544', desc: '', args: []);
  }

  /// `Начать день`
  String get m545 {
    return Intl.message('Начать день', name: 'm545', desc: '', args: []);
  }

  /// `На Android и iOS передача продолжится в фоне и при заблокированном экране. После принудительного закрытия приложения она остановится; рабочий день всегда выключает её автоматически.`
  String get m546 {
    return Intl.message(
      'На Android и iOS передача продолжится в фоне и при заблокированном экране. После принудительного закрытия приложения она остановится; рабочий день всегда выключает её автоматически.',
      name: 'm546',
      desc: '',
      args: [],
    );
  }

  /// `Остановок`
  String get m547 {
    return Intl.message('Остановок', name: 'm547', desc: '', args: []);
  }

  /// `Последняя остановка {p0}`
  String m548(Object p0) {
    return Intl.message(
      'Последняя остановка $p0',
      name: 'm548',
      desc: '',
      args: [p0],
    );
  }

  /// `Администратор ещё не назначил рейс`
  String get m549 {
    return Intl.message(
      'Администратор ещё не назначил рейс',
      name: 'm549',
      desc: '',
      args: [],
    );
  }

  /// `Доступна`
  String get m550 {
    return Intl.message('Доступна', name: 'm550', desc: '', args: []);
  }

  /// `Выключена`
  String get m551 {
    return Intl.message('Выключена', name: 'm551', desc: '', args: []);
  }

  /// `Передача геолокации`
  String get m552 {
    return Intl.message(
      'Передача геолокации',
      name: 'm552',
      desc: '',
      args: [],
    );
  }

  /// `Используйте переключатель выше`
  String get m553 {
    return Intl.message(
      'Используйте переключатель выше',
      name: 'm553',
      desc: '',
      args: [],
    );
  }

  /// `Сначала нажмите «Начать день»`
  String get m554 {
    return Intl.message(
      'Сначала нажмите «Начать день»',
      name: 'm554',
      desc: '',
      args: [],
    );
  }

  /// `Остановки и плановое прибытие`
  String get m555 {
    return Intl.message(
      'Остановки и плановое прибытие',
      name: 'm555',
      desc: '',
      args: [],
    );
  }

  /// `Расписание изменяется администратором`
  String get m556 {
    return Intl.message(
      'Расписание изменяется администратором',
      name: 'm556',
      desc: '',
      args: [],
    );
  }

  /// `Расписание пока недоступно`
  String get m557 {
    return Intl.message(
      'Расписание пока недоступно',
      name: 'm557',
      desc: '',
      args: [],
    );
  }

  /// `Администратор добавит маршрут и остановки.`
  String get m558 {
    return Intl.message(
      'Администратор добавит маршрут и остановки.',
      name: 'm558',
      desc: '',
      args: [],
    );
  }

  /// `Заявка на доп. смену`
  String get m559 {
    return Intl.message(
      'Заявка на доп. смену',
      name: 'm559',
      desc: '',
      args: [],
    );
  }

  /// `Тип смены`
  String get m560 {
    return Intl.message('Тип смены', name: 'm560', desc: '', args: []);
  }

  /// `Заявка отправлена администратору`
  String get m561 {
    return Intl.message(
      'Заявка отправлена администратору',
      name: 'm561',
      desc: '',
      args: [],
    );
  }

  /// `Отправить`
  String get m562 {
    return Intl.message('Отправить', name: 'm562', desc: '', args: []);
  }

  /// `Понедельник`
  String get m563 {
    return Intl.message('Понедельник', name: 'm563', desc: '', args: []);
  }

  /// `Вторник`
  String get m564 {
    return Intl.message('Вторник', name: 'm564', desc: '', args: []);
  }

  /// `Среда`
  String get m565 {
    return Intl.message('Среда', name: 'm565', desc: '', args: []);
  }

  /// `Четверг`
  String get m566 {
    return Intl.message('Четверг', name: 'm566', desc: '', args: []);
  }

  /// `Пятница`
  String get m567 {
    return Intl.message('Пятница', name: 'm567', desc: '', args: []);
  }

  /// `Суббота`
  String get m568 {
    return Intl.message('Суббота', name: 'm568', desc: '', args: []);
  }

  /// `Воскресенье`
  String get m569 {
    return Intl.message('Воскресенье', name: 'm569', desc: '', args: []);
  }

  /// `января`
  String get m570 {
    return Intl.message('января', name: 'm570', desc: '', args: []);
  }

  /// `февраля`
  String get m571 {
    return Intl.message('февраля', name: 'm571', desc: '', args: []);
  }

  /// `марта`
  String get m572 {
    return Intl.message('марта', name: 'm572', desc: '', args: []);
  }

  /// `апреля`
  String get m573 {
    return Intl.message('апреля', name: 'm573', desc: '', args: []);
  }

  /// `мая`
  String get m574 {
    return Intl.message('мая', name: 'm574', desc: '', args: []);
  }

  /// `июня`
  String get m575 {
    return Intl.message('июня', name: 'm575', desc: '', args: []);
  }

  /// `июля`
  String get m576 {
    return Intl.message('июля', name: 'm576', desc: '', args: []);
  }

  /// `августа`
  String get m577 {
    return Intl.message('августа', name: 'm577', desc: '', args: []);
  }

  /// `сентября`
  String get m578 {
    return Intl.message('сентября', name: 'm578', desc: '', args: []);
  }

  /// `октября`
  String get m579 {
    return Intl.message('октября', name: 'm579', desc: '', args: []);
  }

  /// `ноября`
  String get m580 {
    return Intl.message('ноября', name: 'm580', desc: '', args: []);
  }

  /// `декабря`
  String get m581 {
    return Intl.message('декабря', name: 'm581', desc: '', args: []);
  }

  /// `Люди на моей смене`
  String get m582 {
    return Intl.message('Люди на моей смене', name: 'm582', desc: '', args: []);
  }

  /// `Коллеги по месту работы`
  String get m583 {
    return Intl.message(
      'Коллеги по месту работы',
      name: 'm583',
      desc: '',
      args: [],
    );
  }

  /// `Пассажиры на моём рейсе`
  String get m584 {
    return Intl.message(
      'Пассажиры на моём рейсе',
      name: 'm584',
      desc: '',
      args: [],
    );
  }

  /// `Водители`
  String get m585 {
    return Intl.message('Водители', name: 'm585', desc: '', args: []);
  }

  /// `Рабочие`
  String get m586 {
    return Intl.message('Рабочие', name: 'm586', desc: '', args: []);
  }

  /// `Рабочие · {p0}`
  String m587(Object p0) {
    return Intl.message('Рабочие · $p0', name: 'm587', desc: '', args: [p0]);
  }

  /// `Администраторы`
  String get m588 {
    return Intl.message('Администраторы', name: 'm588', desc: '', args: []);
  }

  /// `Другие роли`
  String get m589 {
    return Intl.message('Другие роли', name: 'm589', desc: '', args: []);
  }

  /// `Пассажиры рейсов и контакты сотрудников`
  String get m590 {
    return Intl.message(
      'Пассажиры рейсов и контакты сотрудников',
      name: 'm590',
      desc: '',
      args: [],
    );
  }

  /// `Контакты коллег: поиск и фильтр по смене, месту работы и роли`
  String get m591 {
    return Intl.message(
      'Контакты коллег: поиск и фильтр по смене, месту работы и роли',
      name: 'm591',
      desc: '',
      args: [],
    );
  }

  /// `Пассажиры и контакты`
  String get m592 {
    return Intl.message(
      'Пассажиры и контакты',
      name: 'm592',
      desc: '',
      args: [],
    );
  }

  /// `Команда`
  String get m593 {
    return Intl.message('Команда', name: 'm593', desc: '', args: []);
  }

  /// `Обновить справочник`
  String get m594 {
    return Intl.message(
      'Обновить справочник',
      name: 'm594',
      desc: '',
      args: [],
    );
  }

  /// `Найти пассажира или сотрудника`
  String get m595 {
    return Intl.message(
      'Найти пассажира или сотрудника',
      name: 'm595',
      desc: '',
      args: [],
    );
  }

  /// `Найти в команде`
  String get m596 {
    return Intl.message('Найти в команде', name: 'm596', desc: '', args: []);
  }

  /// `Имя, работа, роль, телефон или e-mail`
  String get m597 {
    return Intl.message(
      'Имя, работа, роль, телефон или e-mail',
      name: 'm597',
      desc: '',
      args: [],
    );
  }

  /// `Пассажиры`
  String get m598 {
    return Intl.message('Пассажиры', name: 'm598', desc: '', args: []);
  }

  /// `Все`
  String get m599 {
    return Intl.message('Все', name: 'm599', desc: '', args: []);
  }

  /// `Моя смена`
  String get m600 {
    return Intl.message('Моя смена', name: 'm600', desc: '', args: []);
  }

  /// `Моя работа`
  String get m601 {
    return Intl.message('Моя работа', name: 'm601', desc: '', args: []);
  }

  /// `Никого не найдено`
  String get m602 {
    return Intl.message('Никого не найдено', name: 'm602', desc: '', args: []);
  }

  /// `Измените поиск или выбранную категорию.`
  String get m603 {
    return Intl.message(
      'Измените поиск или выбранную категорию.',
      name: 'm603',
      desc: '',
      args: [],
    );
  }

  /// `{p0} чел.`
  String m604(Object p0) {
    return Intl.message('$p0 чел.', name: 'm604', desc: '', args: [p0]);
  }

  /// `Справочник пока недоступен`
  String get m605 {
    return Intl.message(
      'Справочник пока недоступен',
      name: 'm605',
      desc: '',
      args: [],
    );
  }

  /// `Повторить`
  String get m606 {
    return Intl.message('Повторить', name: 'm606', desc: '', args: []);
  }

  /// `Не удалось открыть приложение`
  String get m607 {
    return Intl.message(
      'Не удалось открыть приложение',
      name: 'm607',
      desc: '',
      args: [],
    );
  }

  /// `Позвонить`
  String get m608 {
    return Intl.message('Позвонить', name: 'm608', desc: '', args: []);
  }

  /// `Написать e-mail`
  String get m609 {
    return Intl.message('Написать e-mail', name: 'm609', desc: '', args: []);
  }

  /// `{p0} Kč/ч`
  String m610(Object p0) {
    return Intl.message('$p0 Kč/ч', name: 'm610', desc: '', args: [p0]);
  }

  /// `Рейс не указан`
  String get m611 {
    return Intl.message('Рейс не указан', name: 'm611', desc: '', args: []);
  }

  /// `{p0} ч {p1} мин`
  String m612(Object p0, Object p1) {
    return Intl.message(
      '$p0 ч $p1 мин',
      name: 'm612',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Запланирован`
  String get m613 {
    return Intl.message('Запланирован', name: 'm613', desc: '', args: []);
  }

  /// `В рейсе`
  String get m614 {
    return Intl.message('В рейсе', name: 'm614', desc: '', args: []);
  }

  /// `Завершён`
  String get m615 {
    return Intl.message('Завершён', name: 'm615', desc: '', args: []);
  }

  /// `Отменён`
  String get m616 {
    return Intl.message('Отменён', name: 'm616', desc: '', args: []);
  }

  /// `Аккаунт отключён администратором.`
  String get m617 {
    return Intl.message(
      'Аккаунт отключён администратором.',
      name: 'm617',
      desc: '',
      args: [],
    );
  }

  /// `Сессия истекла. Войдите снова.`
  String get m618 {
    return Intl.message(
      'Сессия истекла. Войдите снова.',
      name: 'm618',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось обновить данные сессии`
  String get m619 {
    return Intl.message(
      'Не удалось обновить данные сессии',
      name: 'm619',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось восстановить сохранённую сессию`
  String get m620 {
    return Intl.message(
      'Не удалось восстановить сохранённую сессию',
      name: 'm620',
      desc: '',
      args: [],
    );
  }

  /// `Что-то пошло не так. Повторите попытку.`
  String get m621 {
    return Intl.message(
      'Что-то пошло не так. Повторите попытку.',
      name: 'm621',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось переключить рабочий режим`
  String get m622 {
    return Intl.message(
      'Не удалось переключить рабочий режим',
      name: 'm622',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить фотографию`
  String get m623 {
    return Intl.message(
      'Не удалось загрузить фотографию',
      name: 'm623',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось обновить положения водителей`
  String get m624 {
    return Intl.message(
      'Не удалось обновить положения водителей',
      name: 'm624',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось обновить справочник сотрудников`
  String get m625 {
    return Intl.message(
      'Не удалось обновить справочник сотрудников',
      name: 'm625',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось выполнить действие`
  String get m626 {
    return Intl.message(
      'Не удалось выполнить действие',
      name: 'm626',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить настройки`
  String get m627 {
    return Intl.message(
      'Не удалось сохранить настройки',
      name: 'm627',
      desc: '',
      args: [],
    );
  }

  /// `Ещё`
  String get m628 {
    return Intl.message('Ещё', name: 'm628', desc: '', args: []);
  }

  /// `Не удалось подключиться к серверу. Проверьте API и сеть.`
  String get e0 {
    return Intl.message(
      'Не удалось подключиться к серверу. Проверьте API и сеть.',
      name: 'e0',
      desc: '',
      args: [],
    );
  }

  /// `Сервер вернул неверный формат файла`
  String get e1 {
    return Intl.message(
      'Сервер вернул неверный формат файла',
      name: 'e1',
      desc: '',
      args: [],
    );
  }

  /// `Файл должен быть XLSX размером до 5 МБ`
  String get e2 {
    return Intl.message(
      'Файл должен быть XLSX размером до 5 МБ',
      name: 'e2',
      desc: '',
      args: [],
    );
  }

  /// `Выберите JPEG, PNG или WebP размером до 5 МБ`
  String get e3 {
    return Intl.message(
      'Выберите JPEG, PNG или WebP размером до 5 МБ',
      name: 'e3',
      desc: '',
      args: [],
    );
  }

  /// `Некорректный адрес фотографии`
  String get e4 {
    return Intl.message(
      'Некорректный адрес фотографии',
      name: 'e4',
      desc: '',
      args: [],
    );
  }

  /// `Сессия истекла`
  String get e5 {
    return Intl.message('Сессия истекла', name: 'e5', desc: '', args: []);
  }

  /// `Неверный логин или пароль`
  String get e6 {
    return Intl.message(
      'Неверный логин или пароль',
      name: 'e6',
      desc: '',
      args: [],
    );
  }

  /// `Выберите поддерживаемый язык`
  String get e7 {
    return Intl.message(
      'Выберите поддерживаемый язык',
      name: 'e7',
      desc: '',
      args: [],
    );
  }

  /// `Выберите поддерживаемую тему`
  String get e8 {
    return Intl.message(
      'Выберите поддерживаемую тему',
      name: 'e8',
      desc: '',
      args: [],
    );
  }

  /// `Справочник доступен администраторам, водителям и рабочим`
  String get e9 {
    return Intl.message(
      'Справочник доступен администраторам, водителям и рабочим',
      name: 'e9',
      desc: '',
      args: [],
    );
  }

  /// `Аккаунт с таким логином уже существует`
  String get e10 {
    return Intl.message(
      'Аккаунт с таким логином уже существует',
      name: 'e10',
      desc: '',
      args: [],
    );
  }

  /// `Аккаунт не найден`
  String get e11 {
    return Intl.message('Аккаунт не найден', name: 'e11', desc: '', args: []);
  }

  /// `Нельзя удалить единственного администратора`
  String get e12 {
    return Intl.message(
      'Нельзя удалить единственного администратора',
      name: 'e12',
      desc: '',
      args: [],
    );
  }

  /// `Роль не найдена`
  String get e13 {
    return Intl.message('Роль не найдена', name: 'e13', desc: '', args: []);
  }

  /// `Системную роль удалить нельзя`
  String get e14 {
    return Intl.message(
      'Системную роль удалить нельзя',
      name: 'e14',
      desc: '',
      args: [],
    );
  }

  /// `Сначала снимите эту роль со всех аккаунтов`
  String get e15 {
    return Intl.message(
      'Сначала снимите эту роль со всех аккаунтов',
      name: 'e15',
      desc: '',
      args: [],
    );
  }

  /// `Сначала удалите все связанные аккаунты и смены`
  String get e16 {
    return Intl.message(
      'Сначала удалите все связанные аккаунты и смены',
      name: 'e16',
      desc: '',
      args: [],
    );
  }

  /// `Место работы не найдено`
  String get e17 {
    return Intl.message(
      'Место работы не найдено',
      name: 'e17',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут с таким кодом уже существует`
  String get e18 {
    return Intl.message(
      'Маршрут с таким кодом уже существует',
      name: 'e18',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут не найден`
  String get e19 {
    return Intl.message('Маршрут не найден', name: 'e19', desc: '', args: []);
  }

  /// `Активный аккаунт не найден`
  String get e20 {
    return Intl.message(
      'Активный аккаунт не найден',
      name: 'e20',
      desc: '',
      args: [],
    );
  }

  /// `Остановку можно назначить только активному рабочему с местом работы`
  String get e21 {
    return Intl.message(
      'Остановку можно назначить только активному рабочему с местом работы',
      name: 'e21',
      desc: '',
      args: [],
    );
  }

  /// `Выберите остановку активного маршрута`
  String get e22 {
    return Intl.message(
      'Выберите остановку активного маршрута',
      name: 'e22',
      desc: '',
      args: [],
    );
  }

  /// `Дата окончания не может быть раньше даты начала`
  String get e23 {
    return Intl.message(
      'Дата окончания не может быть раньше даты начала',
      name: 'e23',
      desc: '',
      args: [],
    );
  }

  /// `Укажите реальную дату в формате ГГГГ-ММ-ДД`
  String get e24 {
    return Intl.message(
      'Укажите реальную дату в формате ГГГГ-ММ-ДД',
      name: 'e24',
      desc: '',
      args: [],
    );
  }

  /// `Назначение остановки не найдено`
  String get e25 {
    return Intl.message(
      'Назначение остановки не найдено',
      name: 'e25',
      desc: '',
      args: [],
    );
  }

  /// `Рейс недоступен`
  String get e26 {
    return Intl.message('Рейс недоступен', name: 'e26', desc: '', args: []);
  }

  /// `Автобус с таким номером уже существует`
  String get e27 {
    return Intl.message(
      'Автобус с таким номером уже существует',
      name: 'e27',
      desc: '',
      args: [],
    );
  }

  /// `Автобус не найден`
  String get e28 {
    return Intl.message('Автобус не найден', name: 'e28', desc: '', args: []);
  }

  /// `Сначала отмените или переназначьте активные рейсы этого автобуса`
  String get e29 {
    return Intl.message(
      'Сначала отмените или переназначьте активные рейсы этого автобуса',
      name: 'e29',
      desc: '',
      args: [],
    );
  }

  /// `Новый рейс можно создать только запланированным`
  String get e30 {
    return Intl.message(
      'Новый рейс можно создать только запланированным',
      name: 'e30',
      desc: '',
      args: [],
    );
  }

  /// `Рейс не найден`
  String get e31 {
    return Intl.message('Рейс не найден', name: 'e31', desc: '', args: []);
  }

  /// `Завершённый рейс нельзя изменить`
  String get e32 {
    return Intl.message(
      'Завершённый рейс нельзя изменить',
      name: 'e32',
      desc: '',
      args: [],
    );
  }

  /// `Завершённый рейс нельзя отменить`
  String get e33 {
    return Intl.message(
      'Завершённый рейс нельзя отменить',
      name: 'e33',
      desc: '',
      args: [],
    );
  }

  /// `Тип смены с таким кодом уже существует`
  String get e34 {
    return Intl.message(
      'Тип смены с таким кодом уже существует',
      name: 'e34',
      desc: '',
      args: [],
    );
  }

  /// `Тип смены не найден`
  String get e35 {
    return Intl.message('Тип смены не найден', name: 'e35', desc: '', args: []);
  }

  /// `Укажите дату начала, рабочие дни и хотя бы одну смену`
  String get e36 {
    return Intl.message(
      'Укажите дату начала, рабочие дни и хотя бы одну смену',
      name: 'e36',
      desc: '',
      args: [],
    );
  }

  /// `Тип смены недоступен сотруднику`
  String get e37 {
    return Intl.message(
      'Тип смены недоступен сотруднику',
      name: 'e37',
      desc: '',
      args: [],
    );
  }

  /// `Требуются права администратора`
  String get e38 {
    return Intl.message(
      'Требуются права администратора',
      name: 'e38',
      desc: '',
      args: [],
    );
  }

  /// `Укажите одновременно начало и конец смены`
  String get e39 {
    return Intl.message(
      'Укажите одновременно начало и конец смены',
      name: 'e39',
      desc: '',
      args: [],
    );
  }

  /// `Время должно быть в формате ЧЧ:ММ`
  String get e40 {
    return Intl.message(
      'Время должно быть в формате ЧЧ:ММ',
      name: 'e40',
      desc: '',
      args: [],
    );
  }

  /// `Изменение смены не найдено`
  String get e41 {
    return Intl.message(
      'Изменение смены не найдено',
      name: 'e41',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось создать заявку`
  String get e42 {
    return Intl.message(
      'Не удалось создать заявку',
      name: 'e42',
      desc: '',
      args: [],
    );
  }

  /// `Заявка не найдена`
  String get e43 {
    return Intl.message('Заявка не найдена', name: 'e43', desc: '', args: []);
  }

  /// `Дополнительная смена не найдена`
  String get e44 {
    return Intl.message(
      'Дополнительная смена не найдена',
      name: 'e44',
      desc: '',
      args: [],
    );
  }

  /// `Водителю нужно назначить маршрут`
  String get e45 {
    return Intl.message(
      'Водителю нужно назначить маршрут',
      name: 'e45',
      desc: '',
      args: [],
    );
  }

  /// `Рабочий день уже начат`
  String get e46 {
    return Intl.message(
      'Рабочий день уже начат',
      name: 'e46',
      desc: '',
      args: [],
    );
  }

  /// `Рабочий день не начат`
  String get e47 {
    return Intl.message(
      'Рабочий день не начат',
      name: 'e47',
      desc: '',
      args: [],
    );
  }

  /// `Карта доступна рабочим и администраторам`
  String get e48 {
    return Intl.message(
      'Карта доступна рабочим и администраторам',
      name: 'e48',
      desc: '',
      args: [],
    );
  }

  /// `Сначала начните рабочий день`
  String get e49 {
    return Intl.message(
      'Сначала начните рабочий день',
      name: 'e49',
      desc: '',
      args: [],
    );
  }

  /// `Сначала включите показ геолокации`
  String get e50 {
    return Intl.message(
      'Сначала включите показ геолокации',
      name: 'e50',
      desc: '',
      args: [],
    );
  }

  /// `Неверный период сверхчасов`
  String get e51 {
    return Intl.message(
      'Неверный период сверхчасов',
      name: 'e51',
      desc: '',
      args: [],
    );
  }

  /// `Выберите активного рабочего или водителя`
  String get e52 {
    return Intl.message(
      'Выберите активного рабочего или водителя',
      name: 'e52',
      desc: '',
      args: [],
    );
  }

  /// `Сверхчасы должны быть от 1 до 720 минут`
  String get e53 {
    return Intl.message(
      'Сверхчасы должны быть от 1 до 720 минут',
      name: 'e53',
      desc: '',
      args: [],
    );
  }

  /// `Сверхчасы не найдены`
  String get e54 {
    return Intl.message(
      'Сверхчасы не найдены',
      name: 'e54',
      desc: '',
      args: [],
    );
  }

  /// `Отменённые сверхчасы нельзя изменить`
  String get e55 {
    return Intl.message(
      'Отменённые сверхчасы нельзя изменить',
      name: 'e55',
      desc: '',
      args: [],
    );
  }

  /// `Отчёт доступен только рабочим`
  String get e56 {
    return Intl.message(
      'Отчёт доступен только рабочим',
      name: 'e56',
      desc: '',
      args: [],
    );
  }

  /// `Неверный период отчёта`
  String get e57 {
    return Intl.message(
      'Неверный период отчёта',
      name: 'e57',
      desc: '',
      args: [],
    );
  }

  /// `Фотография не найдена`
  String get e58 {
    return Intl.message(
      'Фотография не найдена',
      name: 'e58',
      desc: '',
      args: [],
    );
  }

  /// `Выберите активный маршрут`
  String get e59 {
    return Intl.message(
      'Выберите активный маршрут',
      name: 'e59',
      desc: '',
      args: [],
    );
  }

  /// `Выберите активный аккаунт водителя`
  String get e60 {
    return Intl.message(
      'Выберите активный аккаунт водителя',
      name: 'e60',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут должен совпадать с маршрутом, назначенным водителю`
  String get e61 {
    return Intl.message(
      'Маршрут должен совпадать с маршрутом, назначенным водителю',
      name: 'e61',
      desc: '',
      args: [],
    );
  }

  /// `Выберите активный автобус`
  String get e62 {
    return Intl.message(
      'Выберите активный автобус',
      name: 'e62',
      desc: '',
      args: [],
    );
  }

  /// `Водитель или автобус уже назначены на это время`
  String get e63 {
    return Intl.message(
      'Водитель или автобус уже назначены на это время',
      name: 'e63',
      desc: '',
      args: [],
    );
  }

  /// `Ротацию можно назначить активному рабочему с местом работы`
  String get e64 {
    return Intl.message(
      'Ротацию можно назначить активному рабочему с местом работы',
      name: 'e64',
      desc: '',
      args: [],
    );
  }

  /// `Проверьте длительность перерыва и рабочие дни смены`
  String get e65 {
    return Intl.message(
      'Проверьте длительность перерыва и рабочие дни смены',
      name: 'e65',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось выполнить запрос ({p0}).`
  String apiRequestFailed(Object p0) {
    return Intl.message(
      'Не удалось выполнить запрос ($p0).',
      name: 'apiRequestFailed',
      desc: '',
      args: [p0],
    );
  }

  /// `Сервис временно недоступен`
  String get serviceUnavailable {
    return Intl.message(
      'Сервис временно недоступен',
      name: 'serviceUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · {p1} мест`
  String vehicleDetails(Object p0, Object p1) {
    return Intl.message(
      '$p0 · $p1 мест',
      name: 'vehicleDetails',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Доход за месяц`
  String get mobileIncome {
    return Intl.message(
      'Доход за месяц',
      name: 'mobileIncome',
      desc: '',
      args: [],
    );
  }

  /// `Детали начислений`
  String get mobileIncomeDetails {
    return Intl.message(
      'Детали начислений',
      name: 'mobileIncomeDetails',
      desc: '',
      args: [],
    );
  }

  /// `Предыдущий день`
  String get mobilePreviousDay {
    return Intl.message(
      'Предыдущий день',
      name: 'mobilePreviousDay',
      desc: '',
      args: [],
    );
  }

  /// `Следующий день`
  String get mobileNextDay {
    return Intl.message(
      'Следующий день',
      name: 'mobileNextDay',
      desc: '',
      args: [],
    );
  }

  /// `Остановки маршрута`
  String get mobileRouteDetails {
    return Intl.message(
      'Остановки маршрута',
      name: 'mobileRouteDetails',
      desc: '',
      args: [],
    );
  }

  /// `Здравствуйте, {p0}`
  String mobileGreeting(Object p0) {
    return Intl.message(
      'Здравствуйте, $p0',
      name: 'mobileGreeting',
      desc: '',
      args: [p0],
    );
  }

  /// `Начните день и включите геолокацию, чтобы пассажиры видели ваш автобус на карте.`
  String get mobileDriverHint {
    return Intl.message(
      'Начните день и включите геолокацию, чтобы пассажиры видели ваш автобус на карте.',
      name: 'mobileDriverHint',
      desc: '',
      args: [],
    );
  }

  /// `Аванс`
  String get advance {
    return Intl.message('Аванс', name: 'advance', desc: '', args: []);
  }

  /// `Заявки на аванс`
  String get advanceRequests {
    return Intl.message(
      'Заявки на аванс',
      name: 'advanceRequests',
      desc: '',
      args: [],
    );
  }

  /// `Запросить аванс`
  String get requestAdvance {
    return Intl.message(
      'Запросить аванс',
      name: 'requestAdvance',
      desc: '',
      args: [],
    );
  }

  /// `Сумма аванса, Kč`
  String get advanceAmount {
    return Intl.message(
      'Сумма аванса, Kč',
      name: 'advanceAmount',
      desc: '',
      args: [],
    );
  }

  /// `Комментарий (необязательно)`
  String get advanceNote {
    return Intl.message(
      'Комментарий (необязательно)',
      name: 'advanceNote',
      desc: '',
      args: [],
    );
  }

  /// `На рассмотрении`
  String get advancePending {
    return Intl.message(
      'На рассмотрении',
      name: 'advancePending',
      desc: '',
      args: [],
    );
  }

  /// `Одобрен`
  String get advanceApproved {
    return Intl.message('Одобрен', name: 'advanceApproved', desc: '', args: []);
  }

  /// `Отклонён`
  String get advanceRejected {
    return Intl.message(
      'Отклонён',
      name: 'advanceRejected',
      desc: '',
      args: [],
    );
  }

  /// `Авансы за период`
  String get advanceTaken {
    return Intl.message(
      'Авансы за период',
      name: 'advanceTaken',
      desc: '',
      args: [],
    );
  }

  /// `Удержание за авансы`
  String get advanceDeduction {
    return Intl.message(
      'Удержание за авансы',
      name: 'advanceDeduction',
      desc: '',
      args: [],
    );
  }

  /// `Заявок на аванс нет`
  String get advanceEmpty {
    return Intl.message(
      'Заявок на аванс нет',
      name: 'advanceEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Одобрить`
  String get approve {
    return Intl.message('Одобрить', name: 'approve', desc: '', args: []);
  }

  /// `Отклонить`
  String get reject {
    return Intl.message('Отклонить', name: 'reject', desc: '', args: []);
  }

  /// `Профиль`
  String get profile {
    return Intl.message('Профиль', name: 'profile', desc: '', args: []);
  }

  /// `Контактная информация`
  String get contactInformation {
    return Intl.message(
      'Контактная информация',
      name: 'contactInformation',
      desc: '',
      args: [],
    );
  }

  /// `Адрес`
  String get address {
    return Intl.message('Адрес', name: 'address', desc: '', args: []);
  }

  /// `Остановка довоза`
  String get boardingStop {
    return Intl.message(
      'Остановка довоза',
      name: 'boardingStop',
      desc: '',
      args: [],
    );
  }

  /// `Написать в WhatsApp`
  String get writeWhatsApp {
    return Intl.message(
      'Написать в WhatsApp',
      name: 'writeWhatsApp',
      desc: '',
      args: [],
    );
  }

  /// `Позвонить`
  String get call {
    return Intl.message('Позвонить', name: 'call', desc: '', args: []);
  }

  /// `Номер телефона не указан`
  String get noPhone {
    return Intl.message(
      'Номер телефона не указан',
      name: 'noPhone',
      desc: '',
      args: [],
    );
  }

  /// `Заявка на аванс отправлена`
  String get advanceRequestSaved {
    return Intl.message(
      'Заявка на аванс отправлена',
      name: 'advanceRequestSaved',
      desc: '',
      args: [],
    );
  }

  /// `Решение по авансу сохранено`
  String get advanceDecisionSaved {
    return Intl.message(
      'Решение по авансу сохранено',
      name: 'advanceDecisionSaved',
      desc: '',
      args: [],
    );
  }

  /// `Приоритеты дней`
  String get weekdayPriorities {
    return Intl.message(
      'Приоритеты дней',
      name: 'weekdayPriorities',
      desc: '',
      args: [],
    );
  }

  /// `Выберите порядок 1…N. Приоритет 1 — первый день этого типа смены в цикле.`
  String get weekdayPrioritiesHelp {
    return Intl.message(
      'Выберите порядок 1…N. Приоритет 1 — первый день этого типа смены в цикле.',
      name: 'weekdayPrioritiesHelp',
      desc: '',
      args: [],
    );
  }

  /// `Приоритет {p0}`
  String dayPriority(Object p0) {
    return Intl.message(
      'Приоритет $p0',
      name: 'dayPriority',
      desc: '',
      args: [p0],
    );
  }

  /// `День {p0}`
  String priorityCalendarDay(Object p0) {
    return Intl.message(
      'День $p0',
      name: 'priorityCalendarDay',
      desc: '',
      args: [p0],
    );
  }

  /// `Каждый день — ближайшая такая дата после предыдущего. После последнего дня начинается следующий тип смены. Первый этап начинается не раньше даты начала цикла.`
  String get weekdayPriorityCycleHelp {
    return Intl.message(
      'Каждый день — ближайшая такая дата после предыдущего. После последнего дня начинается следующий тип смены. Первый этап начинается не раньше даты начала цикла.',
      name: 'weekdayPriorityCycleHelp',
      desc: '',
      args: [],
    );
  }

  /// `Быстрые действия`
  String get adminQuickActions {
    return Intl.message(
      'Быстрые действия',
      name: 'adminQuickActions',
      desc: '',
      args: [],
    );
  }

  /// `Заявок на рассмотрении: {p0}`
  String adminPendingCount(Object p0) {
    return Intl.message(
      'Заявок на рассмотрении: $p0',
      name: 'adminPendingCount',
      desc: '',
      args: [p0],
    );
  }

  /// `Активных маршрутов: {p0}`
  String adminRoutesCount(Object p0) {
    return Intl.message(
      'Активных маршрутов: $p0',
      name: 'adminRoutesCount',
      desc: '',
      args: [p0],
    );
  }

  /// `Управление маршрутами`
  String get adminManageRoutes {
    return Intl.message(
      'Управление маршрутами',
      name: 'adminManageRoutes',
      desc: '',
      args: [],
    );
  }

  /// `Импорт и экспорт`
  String get adminFiles {
    return Intl.message(
      'Импорт и экспорт',
      name: 'adminFiles',
      desc: '',
      args: [],
    );
  }

  /// `Очистить поиск`
  String get adminClearSearch {
    return Intl.message(
      'Очистить поиск',
      name: 'adminClearSearch',
      desc: '',
      args: [],
    );
  }

  /// `Найдено: {p0}`
  String adminResultsCount(Object p0) {
    return Intl.message(
      'Найдено: $p0',
      name: 'adminResultsCount',
      desc: '',
      args: [p0],
    );
  }

  /// `Неактивные`
  String get adminInactive {
    return Intl.message(
      'Неактивные',
      name: 'adminInactive',
      desc: '',
      args: [],
    );
  }

  /// `Типы смен`
  String get adminShiftTypes {
    return Intl.message(
      'Типы смен',
      name: 'adminShiftTypes',
      desc: '',
      args: [],
    );
  }

  /// `График`
  String get adminSchedule {
    return Intl.message('График', name: 'adminSchedule', desc: '', args: []);
  }

  /// `Отчёты`
  String get adminReports {
    return Intl.message('Отчёты', name: 'adminReports', desc: '', args: []);
  }

  /// `Поиск роли или места работы`
  String get adminDirectorySearch {
    return Intl.message(
      'Поиск роли или места работы',
      name: 'adminDirectorySearch',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут, предприятие или остановка`
  String get adminRouteSearch {
    return Intl.message(
      'Маршрут, предприятие или остановка',
      name: 'adminRouteSearch',
      desc: '',
      args: [],
    );
  }

  /// `Удалить маршрут`
  String get adminRouteDelete {
    return Intl.message(
      'Удалить маршрут',
      name: 'adminRouteDelete',
      desc: '',
      args: [],
    );
  }

  /// `Удалить маршрут «{p0}» из активных списков? История рейсов и остановок сохранится.`
  String adminRouteDeleteConfirm(Object p0) {
    return Intl.message(
      'Удалить маршрут «$p0» из активных списков? История рейсов и остановок сохранится.',
      name: 'adminRouteDeleteConfirm',
      desc: '',
      args: [p0],
    );
  }

  /// `Маршрут удалён из активных списков`
  String get adminRouteDeleted {
    return Intl.message(
      'Маршрут удалён из активных списков',
      name: 'adminRouteDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Сначала отмените запланированные или активные рейсы этого маршрута`
  String get adminRouteDeleteBlocked {
    return Intl.message(
      'Сначала отмените запланированные или активные рейсы этого маршрута',
      name: 'adminRouteDeleteBlocked',
      desc: '',
      args: [],
    );
  }

  /// `Остановки · {p0}`
  String adminStopsCount(Object p0) {
    return Intl.message(
      'Остановки · $p0',
      name: 'adminStopsCount',
      desc: '',
      args: [p0],
    );
  }

  /// `Рейс, водитель, автобус или дата`
  String get adminTransportSearch {
    return Intl.message(
      'Рейс, водитель, автобус или дата',
      name: 'adminTransportSearch',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы`
  String get adminTrips {
    return Intl.message('Рейсы', name: 'adminTrips', desc: '', args: []);
  }

  /// `Сверхчасы`
  String get adminOvertime {
    return Intl.message('Сверхчасы', name: 'adminOvertime', desc: '', args: []);
  }

  /// `Найти тип смены или место работы`
  String get adminShiftSearch {
    return Intl.message(
      'Найти тип смены или место работы',
      name: 'adminShiftSearch',
      desc: '',
      args: [],
    );
  }

  /// `Оплачивается: {p0}`
  String adminPaidTime(Object p0) {
    return Intl.message(
      'Оплачивается: $p0',
      name: 'adminPaidTime',
      desc: '',
      args: [p0],
    );
  }

  /// `Итоги за месяц`
  String get adminPayrollSummary {
    return Intl.message(
      'Итоги за месяц',
      name: 'adminPayrollSummary',
      desc: '',
      args: [],
    );
  }

  /// `Цикл`
  String get adminCycle {
    return Intl.message('Цикл', name: 'adminCycle', desc: '', args: []);
  }

  /// `День`
  String get adminDay {
    return Intl.message('День', name: 'adminDay', desc: '', args: []);
  }

  /// `Заявки`
  String get adminRequests {
    return Intl.message('Заявки', name: 'adminRequests', desc: '', args: []);
  }

  /// `Отменить отпуск / увольнение`
  String get rotationCancelInterruption {
    return Intl.message(
      'Отменить отпуск / увольнение',
      name: 'rotationCancelInterruption',
      desc: '',
      args: [],
    );
  }

  /// `Отменить этот отпуск или увольнение? Цикл продолжится без перерыва. Более поздние назначения сохранятся.`
  String get rotationCancelInterruptionConfirm {
    return Intl.message(
      'Отменить этот отпуск или увольнение? Цикл продолжится без перерыва. Более поздние назначения сохранятся.',
      name: 'rotationCancelInterruptionConfirm',
      desc: '',
      args: [],
    );
  }

  /// `Отмена недоступна: сотруднику уже назначена другая работа или новый период работы.`
  String get rotationInterruptionNewJob {
    return Intl.message(
      'Отмена недоступна: сотруднику уже назначена другая работа или новый период работы.',
      name: 'rotationInterruptionNewJob',
      desc: '',
      args: [],
    );
  }

  /// `Изменить решение`
  String get requestDecisionEdit {
    return Intl.message(
      'Изменить решение',
      name: 'requestDecisionEdit',
      desc: '',
      args: [],
    );
  }

  /// `Отменить решение`
  String get requestDecisionUndo {
    return Intl.message(
      'Отменить решение',
      name: 'requestDecisionUndo',
      desc: '',
      args: [],
    );
  }

  /// `Заявка вернётся на рассмотрение. Её начисления или удержание аванса перестанут учитываться до нового одобрения.`
  String get requestDecisionUndoHint {
    return Intl.message(
      'Заявка вернётся на рассмотрение. Её начисления или удержание аванса перестанут учитываться до нового одобрения.',
      name: 'requestDecisionUndoHint',
      desc: '',
      args: [],
    );
  }

  /// `Решение уже изменилось. Обновите заявки и попробуйте снова.`
  String get requestDecisionChanged {
    return Intl.message(
      'Решение уже изменилось. Обновите заявки и попробуйте снова.',
      name: 'requestDecisionChanged',
      desc: '',
      args: [],
    );
  }

  /// `Имя, заявка или комментарий`
  String get requestSearch {
    return Intl.message(
      'Имя, заявка или комментарий',
      name: 'requestSearch',
      desc: '',
      args: [],
    );
  }

  /// `Решение обновлено`
  String get requestDecisionSaved {
    return Intl.message(
      'Решение обновлено',
      name: 'requestDecisionSaved',
      desc: '',
      args: [],
    );
  }

  /// `У транспорта есть запланированные или текущие рейсы. Сначала отмените или переназначьте их.`
  String get errorVehicleHasTrips {
    return Intl.message(
      'У транспорта есть запланированные или текущие рейсы. Сначала отмените или переназначьте их.',
      name: 'errorVehicleHasTrips',
      desc: '',
      args: [],
    );
  }

  /// `У этого направления есть запланированные рейсы. Сначала отмените их.`
  String get errorRouteDirectionInUse {
    return Intl.message(
      'У этого направления есть запланированные рейсы. Сначала отмените их.',
      name: 'errorRouteDirectionInUse',
      desc: '',
      args: [],
    );
  }

  /// `Остановку нельзя удалить: она назначена пассажиру.`
  String get errorRouteStopInUse {
    return Intl.message(
      'Остановку нельзя удалить: она назначена пассажиру.',
      name: 'errorRouteStopInUse',
      desc: '',
      args: [],
    );
  }

  /// `У рейса в пути нельзя менять водителя, транспорт и время отправления.`
  String get errorTripInProgressLocked {
    return Intl.message(
      'У рейса в пути нельзя менять водителя, транспорт и время отправления.',
      name: 'errorTripInProgressLocked',
      desc: '',
      args: [],
    );
  }

  /// `Такое изменение статуса рейса недоступно.`
  String get errorTripStatusTransition {
    return Intl.message(
      'Такое изменение статуса рейса недоступно.',
      name: 'errorTripStatusTransition',
      desc: '',
      args: [],
    );
  }

  /// `Время отправления должно приходиться на дату рейса (время Праги).`
  String get errorDepartureDateMismatch {
    return Intl.message(
      'Время отправления должно приходиться на дату рейса (время Праги).',
      name: 'errorDepartureDateMismatch',
      desc: '',
      args: [],
    );
  }

  /// `Период повторения должен быть от 0 до 365 дней.`
  String get errorRepeatRange {
    return Intl.message(
      'Период повторения должен быть от 0 до 365 дней.',
      name: 'errorRepeatRange',
      desc: '',
      args: [],
    );
  }

  /// `Ни одна дата в периоде не совпадает с выбранными днями недели.`
  String get errorRepeatEmpty {
    return Intl.message(
      'Ни одна дата в периоде не совпадает с выбранными днями недели.',
      name: 'errorRepeatEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Маршрут не найден или отключён.`
  String get errorRouteUnavailable {
    return Intl.message(
      'Маршрут не найден или отключён.',
      name: 'errorRouteUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Транспорт не найден или отключён.`
  String get errorVehicleUnavailable {
    return Intl.message(
      'Транспорт не найден или отключён.',
      name: 'errorVehicleUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Выберите активного водителя.`
  String get errorDriverUnavailable {
    return Intl.message(
      'Выберите активного водителя.',
      name: 'errorDriverUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `У маршрута нет выбранного направления.`
  String get errorRouteDirectionUnavailable {
    return Intl.message(
      'У маршрута нет выбранного направления.',
      name: 'errorRouteDirectionUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Укажите время остановок этого маршрута: от 0 до 2879 минут после отправления.`
  String get errorStopTimes {
    return Intl.message(
      'Укажите время остановок этого маршрута: от 0 до 2879 минут после отправления.',
      name: 'errorStopTimes',
      desc: '',
      args: [],
    );
  }

  /// `Это действие доступно только для ваших активных рейсов на сегодня.`
  String get errorTripTodayOnly {
    return Intl.message(
      'Это действие доступно только для ваших активных рейсов на сегодня.',
      name: 'errorTripTodayOnly',
      desc: '',
      args: [],
    );
  }

  /// `Запрос на передачу этого рейса уже отправлен.`
  String get errorHandoverPending {
    return Intl.message(
      'Запрос на передачу этого рейса уже отправлен.',
      name: 'errorHandoverPending',
      desc: '',
      args: [],
    );
  }

  /// `Этот запрос уже обработан.`
  String get errorHandoverResolved {
    return Intl.message(
      'Этот запрос уже обработан.',
      name: 'errorHandoverResolved',
      desc: '',
      args: [],
    );
  }

  /// `Этот рейс больше нельзя передать.`
  String get errorHandoverExpired {
    return Intl.message(
      'Этот рейс больше нельзя передать.',
      name: 'errorHandoverExpired',
      desc: '',
      args: [],
    );
  }

  /// `Задержка должна быть от 1 до 240 минут.`
  String get errorDelayRange {
    return Intl.message(
      'Задержка должна быть от 1 до 240 минут.',
      name: 'errorDelayRange',
      desc: '',
      args: [],
    );
  }

  /// `Укажите сообщение или время задержки.`
  String get errorDelayEmpty {
    return Intl.message(
      'Укажите сообщение или время задержки.',
      name: 'errorDelayEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Подождите 30 секунд перед следующим сообщением о задержке.`
  String get errorDelayRateLimit {
    return Intl.message(
      'Подождите 30 секунд перед следующим сообщением о задержке.',
      name: 'errorDelayRateLimit',
      desc: '',
      args: [],
    );
  }

  /// `Удалить автобус?`
  String get vehicleDeleteTitle {
    return Intl.message(
      'Удалить автобус?',
      name: 'vehicleDeleteTitle',
      desc: '',
      args: [],
    );
  }

  /// `{p0} исчезнет из списка транспорта. Если по нему есть рейсы в истории, автобус останется в архиве и удалится вместе с ними.`
  String vehicleDeleteConfirm(Object p0) {
    return Intl.message(
      '$p0 исчезнет из списка транспорта. Если по нему есть рейсы в истории, автобус останется в архиве и удалится вместе с ними.',
      name: 'vehicleDeleteConfirm',
      desc: '',
      args: [p0],
    );
  }

  /// `Автобус удалён`
  String get vehicleDeleted {
    return Intl.message(
      'Автобус удалён',
      name: 'vehicleDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Автобус удалён из списка и сохранён в архиве до удаления его рейсов`
  String get vehicleArchived {
    return Intl.message(
      'Автобус удалён из списка и сохранён в архиве до удаления его рейсов',
      name: 'vehicleArchived',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось удалить автобус`
  String get vehicleDeleteFailed {
    return Intl.message(
      'Не удалось удалить автобус',
      name: 'vehicleDeleteFailed',
      desc: '',
      args: [],
    );
  }

  /// `Ожидают решения`
  String get adminMoreRequestsPending {
    return Intl.message(
      'Ожидают решения',
      name: 'adminMoreRequestsPending',
      desc: '',
      args: [],
    );
  }

  /// `Новых заявок нет`
  String get adminMoreRequestsNone {
    return Intl.message(
      'Новых заявок нет',
      name: 'adminMoreRequestsNone',
      desc: '',
      args: [],
    );
  }

  /// `Роли и предприятия`
  String get adminMoreDirectoriesHint {
    return Intl.message(
      'Роли и предприятия',
      name: 'adminMoreDirectoriesHint',
      desc: '',
      args: [],
    );
  }

  /// `Остановки и время прибытия`
  String get adminMoreRoutesHint {
    return Intl.message(
      'Остановки и время прибытия',
      name: 'adminMoreRoutesHint',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы и автобусы`
  String get adminMoreTransportHint {
    return Intl.message(
      'Рейсы и автобусы',
      name: 'adminMoreTransportHint',
      desc: '',
      args: [],
    );
  }

  /// `Водители в реальном времени`
  String get adminMoreMapHint {
    return Intl.message(
      'Водители в реальном времени',
      name: 'adminMoreMapHint',
      desc: '',
      args: [],
    );
  }

  /// `Тема, язык и аккаунт`
  String get adminMoreSettingsHint {
    return Intl.message(
      'Тема, язык и аккаунт',
      name: 'adminMoreSettingsHint',
      desc: '',
      args: [],
    );
  }

  /// `Выберите выходной день. Доп. смена пройдёт как ваша обычная смена — отдельно выбирать её не нужно.`
  String get extraShiftHint {
    return Intl.message(
      'Выберите выходной день. Доп. смена пройдёт как ваша обычная смена — отдельно выбирать её не нужно.',
      name: 'extraShiftHint',
      desc: '',
      args: [],
    );
  }

  /// `Как ваша смена {p0}`
  String extraShiftAsRegular(Object p0) {
    return Intl.message(
      'Как ваша смена $p0',
      name: 'extraShiftAsRegular',
      desc: '',
      args: [p0],
    );
  }

  /// `В этот день у вас уже есть смена. Выберите выходной.`
  String get extraShiftOnWorkday {
    return Intl.message(
      'В этот день у вас уже есть смена. Выберите выходной.',
      name: 'extraShiftOnWorkday',
      desc: '',
      args: [],
    );
  }

  /// `В этот день вы отсутствуете — доп. смену взять нельзя.`
  String get extraShiftUnavailable {
    return Intl.message(
      'В этот день вы отсутствуете — доп. смену взять нельзя.',
      name: 'extraShiftUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Доп. смена на эту дату уже есть или ждёт решения.`
  String get extraShiftExists {
    return Intl.message(
      'Доп. смена на эту дату уже есть или ждёт решения.',
      name: 'extraShiftExists',
      desc: '',
      args: [],
    );
  }

  /// `У вас пока нет обычной смены, которую можно повторить.`
  String get extraShiftNoSchedule {
    return Intl.message(
      'У вас пока нет обычной смены, которую можно повторить.',
      name: 'extraShiftNoSchedule',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить график. Попробуйте ещё раз.`
  String get extraShiftScheduleFailed {
    return Intl.message(
      'Не удалось загрузить график. Попробуйте ещё раз.',
      name: 'extraShiftScheduleFailed',
      desc: '',
      args: [],
    );
  }

  /// `Без смены в этот день`
  String get adminDayOffHint {
    return Intl.message(
      'Без смены в этот день',
      name: 'adminDayOffHint',
      desc: '',
      args: [],
    );
  }

  /// `Общая`
  String get adminShiftGlobal {
    return Intl.message('Общая', name: 'adminShiftGlobal', desc: '', args: []);
  }

  /// `обычно {p0}`
  String adminShiftUsually(Object p0) {
    return Intl.message(
      'обычно $p0',
      name: 'adminShiftUsually',
      desc: '',
      args: [p0],
    );
  }

  /// `Проверяем график…`
  String get adminExtraShiftChecking {
    return Intl.message(
      'Проверяем график…',
      name: 'adminExtraShiftChecking',
      desc: '',
      args: [],
    );
  }

  /// `В этот день у работника уже есть смена`
  String get adminExtraShiftOnWorkday {
    return Intl.message(
      'В этот день у работника уже есть смена',
      name: 'adminExtraShiftOnWorkday',
      desc: '',
      args: [],
    );
  }

  /// `Работник отсутствует в этот день`
  String get adminExtraShiftUnavailable {
    return Intl.message(
      'Работник отсутствует в этот день',
      name: 'adminExtraShiftUnavailable',
      desc: '',
      args: [],
    );
  }

  /// `Доп. смена на эту дату уже есть или ждёт решения`
  String get adminExtraShiftExists {
    return Intl.message(
      'Доп. смена на эту дату уже есть или ждёт решения',
      name: 'adminExtraShiftExists',
      desc: '',
      args: [],
    );
  }

  /// `У работника нет обычной смены, которую можно повторить`
  String get adminExtraShiftNoSchedule {
    return Intl.message(
      'У работника нет обычной смены, которую можно повторить',
      name: 'adminExtraShiftNoSchedule',
      desc: '',
      args: [],
    );
  }

  /// `Комментарий для работника (необязательно)`
  String get adminExtraShiftNote {
    return Intl.message(
      'Комментарий для работника (необязательно)',
      name: 'adminExtraShiftNote',
      desc: '',
      args: [],
    );
  }

  /// `Доп. смена назначена`
  String get adminExtraShiftAssigned {
    return Intl.message(
      'Доп. смена назначена',
      name: 'adminExtraShiftAssigned',
      desc: '',
      args: [],
    );
  }

  /// `Начните вводить имя, логин или предприятие`
  String get adminWorkerSearchPrompt {
    return Intl.message(
      'Начните вводить имя, логин или предприятие',
      name: 'adminWorkerSearchPrompt',
      desc: '',
      args: [],
    );
  }

  /// `Как смена {p0}`
  String adminExtraShiftAsRegular(Object p0) {
    return Intl.message(
      'Как смена $p0',
      name: 'adminExtraShiftAsRegular',
      desc: '',
      args: [p0],
    );
  }

  /// `Время`
  String get shiftTypeSectionTime {
    return Intl.message(
      'Время',
      name: 'shiftTypeSectionTime',
      desc: '',
      args: [],
    );
  }

  /// `Начало`
  String get shiftTypeStart {
    return Intl.message('Начало', name: 'shiftTypeStart', desc: '', args: []);
  }

  /// `Конец`
  String get shiftTypeEnd {
    return Intl.message('Конец', name: 'shiftTypeEnd', desc: '', args: []);
  }

  /// `Перерыв, мин`
  String get shiftTypeBreak {
    return Intl.message(
      'Перерыв, мин',
      name: 'shiftTypeBreak',
      desc: '',
      args: [],
    );
  }

  /// `Оплачивается {p0} — перерыв не оплачивается`
  String shiftTypePaidSummary(Object p0) {
    return Intl.message(
      'Оплачивается $p0 — перерыв не оплачивается',
      name: 'shiftTypePaidSummary',
      desc: '',
      args: [p0],
    );
  }

  /// `Оплата`
  String get shiftTypeSectionPay {
    return Intl.message(
      'Оплата',
      name: 'shiftTypeSectionPay',
      desc: '',
      args: [],
    );
  }

  /// `Видно только администратору`
  String get shiftTypeAdminOnly {
    return Intl.message(
      'Видно только администратору',
      name: 'shiftTypeAdminOnly',
      desc: '',
      args: [],
    );
  }

  /// `Агентурная ставка`
  String get shiftTypeAgencyRate {
    return Intl.message(
      'Агентурная ставка',
      name: 'shiftTypeAgencyRate',
      desc: '',
      args: [],
    );
  }

  /// `Ставка сотрудника`
  String get shiftTypeAgencyRateHint {
    return Intl.message(
      'Ставка сотрудника',
      name: 'shiftTypeAgencyRateHint',
      desc: '',
      args: [],
    );
  }

  /// `Доплата`
  String get shiftTypeAgencyBonus {
    return Intl.message(
      'Доплата',
      name: 'shiftTypeAgencyBonus',
      desc: '',
      args: [],
    );
  }

  /// `Пустая ставка — берётся ставка сотрудника. Доплата добавляется за каждый оплачиваемый час.`
  String get shiftTypePayHelp {
    return Intl.message(
      'Пустая ставка — берётся ставка сотрудника. Доплата добавляется за каждый оплачиваемый час.',
      name: 'shiftTypePayHelp',
      desc: '',
      args: [],
    );
  }

  /// `Где действует`
  String get shiftTypeSectionWhere {
    return Intl.message(
      'Где действует',
      name: 'shiftTypeSectionWhere',
      desc: '',
      args: [],
    );
  }

  /// `Его можно назначать работникам`
  String get shiftTypeActiveHelp {
    return Intl.message(
      'Его можно назначать работникам',
      name: 'shiftTypeActiveHelp',
      desc: '',
      args: [],
    );
  }

  /// `Задать порядок дней в цикле`
  String get shiftTypePriorityOff {
    return Intl.message(
      'Задать порядок дней в цикле',
      name: 'shiftTypePriorityOff',
      desc: '',
      args: [],
    );
  }

  /// `Нажимайте дни по порядку: 1 — первый день этого типа в цикле`
  String get shiftTypePriorityOn {
    return Intl.message(
      'Нажимайте дни по порядку: 1 — первый день этого типа в цикле',
      name: 'shiftTypePriorityOn',
      desc: '',
      args: [],
    );
  }

  /// `Общая смена для каждого предприятия`
  String get shiftTypeAllWorkplacesHint {
    return Intl.message(
      'Общая смена для каждого предприятия',
      name: 'shiftTypeAllWorkplacesHint',
      desc: '',
      args: [],
    );
  }

  /// `Действует там, где нет отдельной даты`
  String get salaryPaymentGlobalHint {
    return Intl.message(
      'Действует там, где нет отдельной даты',
      name: 'salaryPaymentGlobalHint',
      desc: '',
      args: [],
    );
  }

  /// `Найти место работы`
  String get workplaceSearchHint {
    return Intl.message(
      'Найти место работы',
      name: 'workplaceSearchHint',
      desc: '',
      args: [],
    );
  }

  /// `Место работы не найдено`
  String get workplaceSearchEmpty {
    return Intl.message(
      'Место работы не найдено',
      name: 'workplaceSearchEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Поиск`
  String get pickerSearchHint {
    return Intl.message('Поиск', name: 'pickerSearchHint', desc: '', args: []);
  }

  /// `Ничего не найдено`
  String get pickerSearchEmpty {
    return Intl.message(
      'Ничего не найдено',
      name: 'pickerSearchEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Остановку рабочего можно выбрать только в направлении «На работу»`
  String get routeStopNotInbound {
    return Intl.message(
      'Остановку рабочего можно выбрать только в направлении «На работу»',
      name: 'routeStopNotInbound',
      desc: '',
      args: [],
    );
  }

  /// `Его можно назначать на рейсы и рабочим`
  String get routeActiveHelp {
    return Intl.message(
      'Его можно назначать на рейсы и рабочим',
      name: 'routeActiveHelp',
      desc: '',
      args: [],
    );
  }

  /// `Направления`
  String get routeDirections {
    return Intl.message(
      'Направления',
      name: 'routeDirections',
      desc: '',
      args: [],
    );
  }

  /// `Направление используется`
  String get routeDirectionUsed {
    return Intl.message(
      'Направление используется',
      name: 'routeDirectionUsed',
      desc: '',
      args: [],
    );
  }

  /// `не используется`
  String get routeDirectionOff {
    return Intl.message(
      'не используется',
      name: 'routeDirectionOff',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · остановок: {p1}`
  String routeTabSummary(Object p0, Object p1) {
    return Intl.message(
      '$p0 · остановок: $p1',
      name: 'routeTabSummary',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `остановок: {p0}`
  String routeStopsTotal(Object p0) {
    return Intl.message(
      'остановок: $p0',
      name: 'routeStopsTotal',
      desc: '',
      args: [p0],
    );
  }

  /// `Добавить остановку`
  String get routeAddStop {
    return Intl.message(
      'Добавить остановку',
      name: 'routeAddStop',
      desc: '',
      args: [],
    );
  }

  /// `Остановка {p0}`
  String routeStopNumber(Object p0) {
    return Intl.message(
      'Остановка $p0',
      name: 'routeStopNumber',
      desc: '',
      args: [p0],
    );
  }

  /// `Без названия`
  String get routeStopUnnamed {
    return Intl.message(
      'Без названия',
      name: 'routeStopUnnamed',
      desc: '',
      args: [],
    );
  }

  /// `Свернуть`
  String get routeStopCollapse {
    return Intl.message(
      'Свернуть',
      name: 'routeStopCollapse',
      desc: '',
      args: [],
    );
  }

  /// `Дата смены`
  String get overtimeShiftDate {
    return Intl.message(
      'Дата смены',
      name: 'overtimeShiftDate',
      desc: '',
      args: [],
    );
  }

  /// `До смены`
  String get overtimeBefore {
    return Intl.message('До смены', name: 'overtimeBefore', desc: '', args: []);
  }

  /// `После смены`
  String get overtimeAfter {
    return Intl.message(
      'После смены',
      name: 'overtimeAfter',
      desc: '',
      args: [],
    );
  }

  /// `Нет`
  String get overtimeNone {
    return Intl.message('Нет', name: 'overtimeNone', desc: '', args: []);
  }

  /// `Указать время`
  String get overtimePickTime {
    return Intl.message(
      'Указать время',
      name: 'overtimePickTime',
      desc: '',
      args: [],
    );
  }

  /// `{p0} — смена — {p1}`
  String overtimeBarShift(Object p0, Object p1) {
    return Intl.message(
      '$p0 — смена — $p1',
      name: 'overtimeBarShift',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `На рассмотрение`
  String get overtimeTotalLabel {
    return Intl.message(
      'На рассмотрение',
      name: 'overtimeTotalLabel',
      desc: '',
      args: [],
    );
  }

  /// `{p0} до смены`
  String overtimeBreakdownBefore(Object p0) {
    return Intl.message(
      '$p0 до смены',
      name: 'overtimeBreakdownBefore',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0} после`
  String overtimeBreakdownAfter(Object p0) {
    return Intl.message(
      '$p0 после',
      name: 'overtimeBreakdownAfter',
      desc: '',
      args: [p0],
    );
  }

  /// `Укажите, сколько отработали или отработаете до начала или после окончания смены`
  String get overtimeEmptyHint {
    return Intl.message(
      'Укажите, сколько отработали или отработаете до начала или после окончания смены',
      name: 'overtimeEmptyHint',
      desc: '',
      args: [],
    );
  }

  /// `Аванс можно запросить от 2 000 Kč.`
  String get advanceBelowMinimum {
    return Intl.message(
      'Аванс можно запросить от 2 000 Kč.',
      name: 'advanceBelowMinimum',
      desc: '',
      args: [],
    );
  }

  /// `Аванс доступен, когда за этот месяц заработано от 2 000 Kč.`
  String get advanceNotEarned {
    return Intl.message(
      'Аванс доступен, когда за этот месяц заработано от 2 000 Kč.',
      name: 'advanceNotEarned',
      desc: '',
      args: [],
    );
  }

  /// `Аванс не может быть больше доступной суммы.`
  String get advanceExceedsEarned {
    return Intl.message(
      'Аванс не может быть больше доступной суммы.',
      name: 'advanceExceedsEarned',
      desc: '',
      args: [],
    );
  }

  /// `Доступно для аванса`
  String get advanceAvailableLabel {
    return Intl.message(
      'Доступно для аванса',
      name: 'advanceAvailableLabel',
      desc: '',
      args: [],
    );
  }

  /// `К выплате за {p0}: {p1} Kč`
  String advanceAvailableHint(Object p0, Object p1) {
    return Intl.message(
      'К выплате за $p0: $p1 Kč',
      name: 'advanceAvailableHint',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Сумма аванса`
  String get advanceAmountLabel {
    return Intl.message(
      'Сумма аванса',
      name: 'advanceAmountLabel',
      desc: '',
      args: [],
    );
  }

  /// `Всё`
  String get advanceAll {
    return Intl.message('Всё', name: 'advanceAll', desc: '', args: []);
  }

  /// `От {p0} до {p1} Kč`
  String advanceRange(Object p0, Object p1) {
    return Intl.message(
      'От $p0 до $p1 Kč',
      name: 'advanceRange',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Останется к выплате`
  String get advanceRemaining {
    return Intl.message(
      'Останется к выплате',
      name: 'advanceRemaining',
      desc: '',
      args: [],
    );
  }

  /// `Аванс пока недоступен`
  String get advanceUnavailableTitle {
    return Intl.message(
      'Аванс пока недоступен',
      name: 'advanceUnavailableTitle',
      desc: '',
      args: [],
    );
  }

  /// `Запросить можно от 2 000 Kč.`
  String get advanceUnavailableBody {
    return Intl.message(
      'Запросить можно от 2 000 Kč.',
      name: 'advanceUnavailableBody',
      desc: '',
      args: [],
    );
  }

  /// `Аванс не может быть больше 10 000 Kč в месяц.`
  String get advanceAboveMaximum {
    return Intl.message(
      'Аванс не может быть больше 10 000 Kč в месяц.',
      name: 'advanceAboveMaximum',
      desc: '',
      args: [],
    );
  }

  /// `Лимит авансов на этот месяц — 10 000 Kč — уже использован.`
  String get advanceLimitReached {
    return Intl.message(
      'Лимит авансов на этот месяц — 10 000 Kč — уже использован.',
      name: 'advanceLimitReached',
      desc: '',
      args: [],
    );
  }

  /// `Сумма аванса должна быть кратна 1 000 Kč.`
  String get advanceNotRound {
    return Intl.message(
      'Сумма аванса должна быть кратна 1 000 Kč.',
      name: 'advanceNotRound',
      desc: '',
      args: [],
    );
  }

  /// `Из зарплаты за {p0}`
  String advanceSalaryMonth(Object p0) {
    return Intl.message(
      'Из зарплаты за $p0',
      name: 'advanceSalaryMonth',
      desc: '',
      args: [p0],
    );
  }

  /// `Зарплата за {p0} выплачивается {p1}. До этого дня аванс берётся из неё.`
  String advancePaidOnHint(Object p0, Object p1) {
    return Intl.message(
      'Зарплата за $p0 выплачивается $p1. До этого дня аванс берётся из неё.',
      name: 'advancePaidOnHint',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Смена сегодня`
  String get homeShiftToday {
    return Intl.message(
      'Смена сегодня',
      name: 'homeShiftToday',
      desc: '',
      args: [],
    );
  }

  /// `Автобус в {p0}`
  String homeBusAt(Object p0) {
    return Intl.message(
      'Автобус в $p0',
      name: 'homeBusAt',
      desc: '',
      args: [p0],
    );
  }

  /// `Время довоза ещё не назначено`
  String get homeBusNotAssigned {
    return Intl.message(
      'Время довоза ещё не назначено',
      name: 'homeBusNotAssigned',
      desc: '',
      args: [],
    );
  }

  /// `через {p0} мин`
  String homeInMinutes(Object p0) {
    return Intl.message(
      'через $p0 мин',
      name: 'homeInMinutes',
      desc: '',
      args: [p0],
    );
  }

  /// `через {p0} ч`
  String homeInHours(Object p0) {
    return Intl.message(
      'через $p0 ч',
      name: 'homeInHours',
      desc: '',
      args: [p0],
    );
  }

  /// `К выплате за {p0}`
  String homePayableFor(Object p0) {
    return Intl.message(
      'К выплате за $p0',
      name: 'homePayableFor',
      desc: '',
      args: [p0],
    );
  }

  /// `Смен: {p0} · {p1}`
  String homeShiftsHours(Object p0, Object p1) {
    return Intl.message(
      'Смен: $p0 · $p1',
      name: 'homeShiftsHours',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Следующая смена`
  String get homeNextShift {
    return Intl.message(
      'Следующая смена',
      name: 'homeNextShift',
      desc: '',
      args: [],
    );
  }

  /// `Завтра`
  String get homeTomorrow {
    return Intl.message('Завтра', name: 'homeTomorrow', desc: '', args: []);
  }

  /// `Не назначена`
  String get homeNotAssigned {
    return Intl.message(
      'Не назначена',
      name: 'homeNotAssigned',
      desc: '',
      args: [],
    );
  }

  /// `Оформление`
  String get settingsAppearance {
    return Intl.message(
      'Оформление',
      name: 'settingsAppearance',
      desc: '',
      args: [],
    );
  }

  /// `Уведомления на телефон`
  String get settingsDeviceNotifications {
    return Intl.message(
      'Уведомления на телефон',
      name: 'settingsDeviceNotifications',
      desc: '',
      args: [],
    );
  }

  /// `Смены, заявки и автобус`
  String get settingsNotificationsHint {
    return Intl.message(
      'Смены, заявки и автобус',
      name: 'settingsNotificationsHint',
      desc: '',
      args: [],
    );
  }

  /// `Выключены`
  String get settingsNotificationsOff {
    return Intl.message(
      'Выключены',
      name: 'settingsNotificationsOff',
      desc: '',
      args: [],
    );
  }

  /// `Аккаунт`
  String get settingsAccount {
    return Intl.message('Аккаунт', name: 'settingsAccount', desc: '', args: []);
  }

  /// `Загрузить новое фото`
  String get avatarUploadNew {
    return Intl.message(
      'Загрузить новое фото',
      name: 'avatarUploadNew',
      desc: '',
      args: [],
    );
  }

  /// `Удалить фото`
  String get avatarDelete {
    return Intl.message(
      'Удалить фото',
      name: 'avatarDelete',
      desc: '',
      args: [],
    );
  }

  /// `Время приезда приблизительное, приходите на остановки заранее`
  String get relativeArrival {
    return Intl.message(
      'Время приезда приблизительное, приходите на остановки заранее',
      name: 'relativeArrival',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительный обед`
  String get extraBreakTitle {
    return Intl.message(
      'Дополнительный обед',
      name: 'extraBreakTitle',
      desc: '',
      args: [],
    );
  }

  /// `Прибавляется к обеду смены в этот день и не оплачивается. Сотрудник получит уведомление.`
  String get extraBreakHint {
    return Intl.message(
      'Прибавляется к обеду смены в этот день и не оплачивается. Сотрудник получит уведомление.',
      name: 'extraBreakHint',
      desc: '',
      args: [],
    );
  }

  /// `Доп. обед {p0} мин · не оплачивается`
  String extraBreakLine(Object p0) {
    return Intl.message(
      'Доп. обед $p0 мин · не оплачивается',
      name: 'extraBreakLine',
      desc: '',
      args: [p0],
    );
  }

  /// `Обед по смене · {p0} мин`
  String extraBreakShiftBreak(Object p0) {
    return Intl.message(
      'Обед по смене · $p0 мин',
      name: 'extraBreakShiftBreak',
      desc: '',
      args: [p0],
    );
  }

  /// `Убрать обед`
  String get extraBreakRemove {
    return Intl.message(
      'Убрать обед',
      name: 'extraBreakRemove',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительный обед назначен`
  String get extraBreakSaved {
    return Intl.message(
      'Дополнительный обед назначен',
      name: 'extraBreakSaved',
      desc: '',
      args: [],
    );
  }

  /// `Дополнительный обед убран`
  String get extraBreakRemoved {
    return Intl.message(
      'Дополнительный обед убран',
      name: 'extraBreakRemoved',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить дополнительный обед`
  String get extraBreakSaveFailed {
    return Intl.message(
      'Не удалось сохранить дополнительный обед',
      name: 'extraBreakSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Укажите от 1 до 240 минут`
  String get extraBreakInvalid {
    return Intl.message(
      'Укажите от 1 до 240 минут',
      name: 'extraBreakInvalid',
      desc: '',
      args: [],
    );
  }

  /// `В этот день у сотрудника нет смены`
  String get extraBreakRequiresShift {
    return Intl.message(
      'В этот день у сотрудника нет смены',
      name: 'extraBreakRequiresShift',
      desc: '',
      args: [],
    );
  }

  /// `Обед должен быть короче оплачиваемого времени смены`
  String get extraBreakTooLong {
    return Intl.message(
      'Обед должен быть короче оплачиваемого времени смены',
      name: 'extraBreakTooLong',
      desc: '',
      args: [],
    );
  }

  /// `Обед: {p0} ({p1} мин) · оплачивается {p2}`
  String lunchesPaid(Object p0, Object p1, Object p2) {
    return Intl.message(
      'Обед: $p0 ($p1 мин) · оплачивается $p2',
      name: 'lunchesPaid',
      desc: '',
      args: [p0, p1, p2],
    );
  }

  /// `Длительность`
  String get extraBreakLength {
    return Intl.message(
      'Длительность',
      name: 'extraBreakLength',
      desc: '',
      args: [],
    );
  }

  /// `Меньше на 5 минут`
  String get extraBreakLess {
    return Intl.message(
      'Меньше на 5 минут',
      name: 'extraBreakLess',
      desc: '',
      args: [],
    );
  }

  /// `Больше на 5 минут`
  String get extraBreakMore {
    return Intl.message(
      'Больше на 5 минут',
      name: 'extraBreakMore',
      desc: '',
      args: [],
    );
  }

  /// `Обед`
  String get extraBreakResultLunch {
    return Intl.message(
      'Обед',
      name: 'extraBreakResultLunch',
      desc: '',
      args: [],
    );
  }

  /// `Оплачивается`
  String get extraBreakResultPaid {
    return Intl.message(
      'Оплачивается',
      name: 'extraBreakResultPaid',
      desc: '',
      args: [],
    );
  }

  /// `{p0} ({p1} мин)`
  String lunchesCount(Object p0, Object p1) {
    return Intl.message(
      '$p0 ($p1 мин)',
      name: 'lunchesCount',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `{p0} мин`
  String lunchLength(Object p0) {
    return Intl.message('$p0 мин', name: 'lunchLength', desc: '', args: [p0]);
  }

  /// `Было {p0} · −{p1} мин`
  String extraBreakWas(Object p0, Object p1) {
    return Intl.message(
      'Было $p0 · −$p1 мин',
      name: 'extraBreakWas',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `+{p0} сверхурочно · оплачивается отдельно`
  String scheduleOvertimeSeparate(Object p0) {
    return Intl.message(
      '+$p0 сверхурочно · оплачивается отдельно',
      name: 'scheduleOvertimeSeparate',
      desc: '',
      args: [p0],
    );
  }

  /// `+{p0} сверхурочно · {p1} оплачивается отдельно`
  String scheduleOvertimePartlySeparate(Object p0, Object p1) {
    return Intl.message(
      '+$p0 сверхурочно · $p1 оплачивается отдельно',
      name: 'scheduleOvertimePartlySeparate',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Вычесть из зарплаты`
  String get deductionAction {
    return Intl.message(
      'Вычесть из зарплаты',
      name: 'deductionAction',
      desc: '',
      args: [],
    );
  }

  /// `вычет`
  String get deductionShort {
    return Intl.message('вычет', name: 'deductionShort', desc: '', args: []);
  }

  /// `Вычеты за {p0}`
  String deductionsFor(Object p0) {
    return Intl.message(
      'Вычеты за $p0',
      name: 'deductionsFor',
      desc: '',
      args: [p0],
    );
  }

  /// `Назначено: {p0} · {p1}`
  String deductionCreatedBy(Object p0, Object p1) {
    return Intl.message(
      'Назначено: $p0 · $p1',
      name: 'deductionCreatedBy',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Назначено · {p0}`
  String deductionCreatedAt(Object p0) {
    return Intl.message(
      'Назначено · $p0',
      name: 'deductionCreatedAt',
      desc: '',
      args: [p0],
    );
  }

  /// `Отменено: {p0} · {p1}`
  String deductionCancelledBy(Object p0, Object p1) {
    return Intl.message(
      'Отменено: $p0 · $p1',
      name: 'deductionCancelledBy',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Отменено · {p0}`
  String deductionCancelledAt(Object p0) {
    return Intl.message(
      'Отменено · $p0',
      name: 'deductionCancelledAt',
      desc: '',
      args: [p0],
    );
  }

  /// `Отменить вычет?`
  String get deductionCancelTitle {
    return Intl.message(
      'Отменить вычет?',
      name: 'deductionCancelTitle',
      desc: '',
      args: [],
    );
  }

  /// `{p0} Kč вернутся в зарплату за {p1}. Сотрудник получит уведомление.`
  String deductionCancelText(Object p0, Object p1) {
    return Intl.message(
      '$p0 Kč вернутся в зарплату за $p1. Сотрудник получит уведомление.',
      name: 'deductionCancelText',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Сумма снята с зарплаты`
  String get deductionSaved {
    return Intl.message(
      'Сумма снята с зарплаты',
      name: 'deductionSaved',
      desc: '',
      args: [],
    );
  }

  /// `Вычет отменён`
  String get deductionCancelled {
    return Intl.message(
      'Вычет отменён',
      name: 'deductionCancelled',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось снять сумму`
  String get deductionSaveFailed {
    return Intl.message(
      'Не удалось снять сумму',
      name: 'deductionSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось отменить вычет`
  String get deductionCancelFailed {
    return Intl.message(
      'Не удалось отменить вычет',
      name: 'deductionCancelFailed',
      desc: '',
      args: [],
    );
  }

  /// `Вычет из зарплаты`
  String get deductionTitle {
    return Intl.message(
      'Вычет из зарплаты',
      name: 'deductionTitle',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · к выплате {p1} Kč`
  String deductionSubtitle(Object p0, Object p1) {
    return Intl.message(
      '$p0 · к выплате $p1 Kč',
      name: 'deductionSubtitle',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Сумма`
  String get deductionAmount {
    return Intl.message('Сумма', name: 'deductionAmount', desc: '', args: []);
  }

  /// `Из зарплаты за`
  String get deductionMonth {
    return Intl.message(
      'Из зарплаты за',
      name: 'deductionMonth',
      desc: '',
      args: [],
    );
  }

  /// `Комментарий`
  String get deductionComment {
    return Intl.message(
      'Комментарий',
      name: 'deductionComment',
      desc: '',
      args: [],
    );
  }

  /// `Было к выплате`
  String get deductionWas {
    return Intl.message(
      'Было к выплате',
      name: 'deductionWas',
      desc: '',
      args: [],
    );
  }

  /// `Станет`
  String get deductionBecomes {
    return Intl.message('Станет', name: 'deductionBecomes', desc: '', args: []);
  }

  /// `Сотрудник увидит: «Снято администратором −{p0} Kč»`
  String deductionEmployeeSees(Object p0) {
    return Intl.message(
      'Сотрудник увидит: «Снято администратором −$p0 Kč»',
      name: 'deductionEmployeeSees',
      desc: '',
      args: [p0],
    );
  }

  /// `Сотрудник получит уведомление с суммой и комментарием.`
  String get deductionHint {
    return Intl.message(
      'Сотрудник получит уведомление с суммой и комментарием.',
      name: 'deductionHint',
      desc: '',
      args: [],
    );
  }

  /// `Вычесть {p0} Kč`
  String deductionSubmit(Object p0) {
    return Intl.message(
      'Вычесть $p0 Kč',
      name: 'deductionSubmit',
      desc: '',
      args: [p0],
    );
  }

  /// `Вычесть`
  String get deductionSubmitEmpty {
    return Intl.message(
      'Вычесть',
      name: 'deductionSubmitEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Больше, чем к выплате: зарплата за месяц уйдёт в минус`
  String get deductionExceeds {
    return Intl.message(
      'Больше, чем к выплате: зарплата за месяц уйдёт в минус',
      name: 'deductionExceeds',
      desc: '',
      args: [],
    );
  }

  /// `Укажите сумму от 1 до 1 000 000 Kč`
  String get deductionInvalidAmount {
    return Intl.message(
      'Укажите сумму от 1 до 1 000 000 Kč',
      name: 'deductionInvalidAmount',
      desc: '',
      args: [],
    );
  }

  /// `Напишите комментарий: до 300 символов`
  String get deductionInvalidComment {
    return Intl.message(
      'Напишите комментарий: до 300 символов',
      name: 'deductionInvalidComment',
      desc: '',
      args: [],
    );
  }

  /// `Зарплата за этот месяц закрыта: изменить её можно за текущий месяц или за прошлый, пока он не выплачен`
  String get deductionMonthClosed {
    return Intl.message(
      'Зарплата за этот месяц закрыта: изменить её можно за текущий месяц или за прошлый, пока он не выплачен',
      name: 'deductionMonthClosed',
      desc: '',
      args: [],
    );
  }

  /// `Зарплату можно изменить только активному рабочему или водителю`
  String get deductionInvalidUser {
    return Intl.message(
      'Зарплату можно изменить только активному рабочему или водителю',
      name: 'deductionInvalidUser',
      desc: '',
      args: [],
    );
  }

  /// `Вычет не найден`
  String get deductionNotFound {
    return Intl.message(
      'Вычет не найден',
      name: 'deductionNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Снято администратором`
  String get deductionByAdmin {
    return Intl.message(
      'Снято администратором',
      name: 'deductionByAdmin',
      desc: '',
      args: [],
    );
  }

  /// `Из зарплаты снята сумма`
  String get notificationSalaryDeducted {
    return Intl.message(
      'Из зарплаты снята сумма',
      name: 'notificationSalaryDeducted',
      desc: '',
      args: [],
    );
  }

  /// `Вычет из зарплаты отменён`
  String get notificationSalaryDeductionCancelled {
    return Intl.message(
      'Вычет из зарплаты отменён',
      name: 'notificationSalaryDeductionCancelled',
      desc: '',
      args: [],
    );
  }

  /// `Сумма, назначенная администратором`
  String get housingSetByAdmin {
    return Intl.message(
      'Сумма, назначенная администратором',
      name: 'housingSetByAdmin',
      desc: '',
      args: [],
    );
  }

  /// `вычеты {p0} %`
  String overviewDeductions(Object p0) {
    return Intl.message(
      'вычеты $p0 %',
      name: 'overviewDeductions',
      desc: '',
      args: [p0],
    );
  }

  /// `К назначению`
  String get overtimeAssignTotal {
    return Intl.message(
      'К назначению',
      name: 'overtimeAssignTotal',
      desc: '',
      args: [],
    );
  }

  /// `Укажите, сколько сотрудник отработал или отработает до начала или после окончания смены`
  String get overtimeAssignEmptyHint {
    return Intl.message(
      'Укажите, сколько сотрудник отработал или отработает до начала или после окончания смены',
      name: 'overtimeAssignEmptyHint',
      desc: '',
      args: [],
    );
  }

  /// `На эту дату у сотрудника нет рабочей смены. Выберите день начала смены или укажите сверхчасы в минутах.`
  String get overtimeAssignNoShift {
    return Intl.message(
      'На эту дату у сотрудника нет рабочей смены. Выберите день начала смены или укажите сверхчасы в минутах.',
      name: 'overtimeAssignNoShift',
      desc: '',
      args: [],
    );
  }

  /// `Выберите сотрудника, чтобы увидеть его смену в этот день`
  String get overtimeAssignPickWorker {
    return Intl.message(
      'Выберите сотрудника, чтобы увидеть его смену в этот день',
      name: 'overtimeAssignPickWorker',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудник увидит этот комментарий`
  String get deductionCommentShown {
    return Intl.message(
      'Сотрудник увидит этот комментарий',
      name: 'deductionCommentShown',
      desc: '',
      args: [],
    );
  }

  /// `Цикл смен`
  String get rotationTitle {
    return Intl.message('Цикл смен', name: 'rotationTitle', desc: '', args: []);
  }

  /// `Начало цикла`
  String get rotationStartLabel {
    return Intl.message(
      'Начало цикла',
      name: 'rotationStartLabel',
      desc: '',
      args: [],
    );
  }

  /// `С даты первого выхода · {p0}`
  String rotationFromFirstDay(Object p0) {
    return Intl.message(
      'С даты первого выхода · $p0',
      name: 'rotationFromFirstDay',
      desc: '',
      args: [p0],
    );
  }

  /// `Недели цикла`
  String get rotationWeeksLabel {
    return Intl.message(
      'Недели цикла',
      name: 'rotationWeeksLabel',
      desc: '',
      args: [],
    );
  }

  /// `Каждая строка — следующая неделя. Рабочие дни берутся из настроек типа смены.`
  String get rotationWeeksHint {
    return Intl.message(
      'Каждая строка — следующая неделя. Рабочие дни берутся из настроек типа смены.',
      name: 'rotationWeeksHint',
      desc: '',
      args: [],
    );
  }

  /// `Длина цикла`
  String get rotationLengthLabel {
    return Intl.message(
      'Длина цикла',
      name: 'rotationLengthLabel',
      desc: '',
      args: [],
    );
  }

  /// `{p0, plural, one{{p0} неделя} few{{p0} недели} many{{p0} недель} other{{p0} недели}}`
  String rotationWeeks(num p0) {
    return Intl.plural(
      p0,
      one: '$p0 неделя',
      few: '$p0 недели',
      many: '$p0 недель',
      other: '$p0 недели',
      name: 'rotationWeeks',
      desc: '',
      args: [p0],
    );
  }

  /// `Начнётся`
  String get rotationStartsLabel {
    return Intl.message(
      'Начнётся',
      name: 'rotationStartsLabel',
      desc: '',
      args: [],
    );
  }

  /// `снова {p0}`
  String rotationOrderAgain(Object p0) {
    return Intl.message(
      'снова $p0',
      name: 'rotationOrderAgain',
      desc: '',
      args: [p0],
    );
  }

  /// `Смена недели {p0}`
  String rotationWeekShift(Object p0) {
    return Intl.message(
      'Смена недели $p0',
      name: 'rotationWeekShift',
      desc: '',
      args: [p0],
    );
  }

  /// `Личные данные`
  String get userSectionPersonal {
    return Intl.message(
      'Личные данные',
      name: 'userSectionPersonal',
      desc: '',
      args: [],
    );
  }

  /// `Вход в приложение`
  String get userSectionLogin {
    return Intl.message(
      'Вход в приложение',
      name: 'userSectionLogin',
      desc: '',
      args: [],
    );
  }

  /// `Роль и оплата`
  String get userSectionRolePay {
    return Intl.message(
      'Роль и оплата',
      name: 'userSectionRolePay',
      desc: '',
      args: [],
    );
  }

  /// `Оплата`
  String get userSectionPay {
    return Intl.message('Оплата', name: 'userSectionPay', desc: '', args: []);
  }

  /// `Работа`
  String get userSectionWork {
    return Intl.message('Работа', name: 'userSectionWork', desc: '', args: []);
  }

  /// `Жильё`
  String get userHousing {
    return Intl.message('Жильё', name: 'userHousing', desc: '', args: []);
  }

  /// `Предоставляется`
  String get userHousingProvided {
    return Intl.message(
      'Предоставляется',
      name: 'userHousingProvided',
      desc: '',
      args: [],
    );
  }

  /// `Доступ`
  String get userAccess {
    return Intl.message('Доступ', name: 'userAccess', desc: '', args: []);
  }

  /// `Первый выход на работу`
  String get userFirstDay {
    return Intl.message(
      'Первый выход на работу',
      name: 'userFirstDay',
      desc: '',
      args: [],
    );
  }

  /// `Не указан`
  String get userFirstDayNone {
    return Intl.message(
      'Не указан',
      name: 'userFirstDayNone',
      desc: '',
      args: [],
    );
  }

  /// `Детали`
  String get userDetails {
    return Intl.message('Детали', name: 'userDetails', desc: '', args: []);
  }

  /// `Зарплата за месяц`
  String get detailsSalaryMonth {
    return Intl.message(
      'Зарплата за месяц',
      name: 'detailsSalaryMonth',
      desc: '',
      args: [],
    );
  }

  /// `План`
  String get detailsPlan {
    return Intl.message('План', name: 'detailsPlan', desc: '', args: []);
  }

  /// `Начислено`
  String get detailsAccrued {
    return Intl.message(
      'Начислено',
      name: 'detailsAccrued',
      desc: '',
      args: [],
    );
  }

  /// `Удержано`
  String get detailsWithheld {
    return Intl.message(
      'Удержано',
      name: 'detailsWithheld',
      desc: '',
      args: [],
    );
  }

  /// `жильё {p0}`
  String detailsHousing(Object p0) {
    return Intl.message(
      'жильё $p0',
      name: 'detailsHousing',
      desc: '',
      args: [p0],
    );
  }

  /// `вычеты {p0}`
  String detailsDeductions(Object p0) {
    return Intl.message(
      'вычеты $p0',
      name: 'detailsDeductions',
      desc: '',
      args: [p0],
    );
  }

  /// `аванс {p0}`
  String detailsAdvance(Object p0) {
    return Intl.message(
      'аванс $p0',
      name: 'detailsAdvance',
      desc: '',
      args: [p0],
    );
  }

  /// `К выплате`
  String get detailsPayable {
    return Intl.message(
      'К выплате',
      name: 'detailsPayable',
      desc: '',
      args: [],
    );
  }

  /// `Сегодня, {p0}`
  String detailsToday(Object p0) {
    return Intl.message(
      'Сегодня, $p0',
      name: 'detailsToday',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0} мин · оплачивается {p1}`
  String detailsLunchValue(Object p0, Object p1) {
    return Intl.message(
      '$p0 мин · оплачивается $p1',
      name: 'detailsLunchValue',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `с {p0}`
  String detailsFrom(Object p0) {
    return Intl.message('с $p0', name: 'detailsFrom', desc: '', args: [p0]);
  }

  /// `до {p0}`
  String detailsUntil(Object p0) {
    return Intl.message('до $p0', name: 'detailsUntil', desc: '', args: [p0]);
  }

  /// `Довоз в этот день`
  String get detailsRides {
    return Intl.message(
      'Довоз в этот день',
      name: 'detailsRides',
      desc: '',
      args: [],
    );
  }

  /// `На этот день довоз не назначен`
  String get detailsNoRides {
    return Intl.message(
      'На этот день довоз не назначен',
      name: 'detailsNoRides',
      desc: '',
      args: [],
    );
  }

  /// `Остановка «{p0}»`
  String detailsRideStop(Object p0) {
    return Intl.message(
      'Остановка «$p0»',
      name: 'detailsRideStop',
      desc: '',
      args: [p0],
    );
  }

  /// `До остановки «{p0}»`
  String detailsRideToStop(Object p0) {
    return Intl.message(
      'До остановки «$p0»',
      name: 'detailsRideToStop',
      desc: '',
      args: [p0],
    );
  }

  /// `водитель {p0}`
  String detailsRideDriver(Object p0) {
    return Intl.message(
      'водитель $p0',
      name: 'detailsRideDriver',
      desc: '',
      args: [p0],
    );
  }

  /// `Рейсы в этот день`
  String get detailsDriverTrips {
    return Intl.message(
      'Рейсы в этот день',
      name: 'detailsDriverTrips',
      desc: '',
      args: [],
    );
  }

  /// `На этот день рейсов нет`
  String get detailsNoTrips {
    return Intl.message(
      'На этот день рейсов нет',
      name: 'detailsNoTrips',
      desc: '',
      args: [],
    );
  }

  /// `Вернуть`
  String get detailsReturn {
    return Intl.message('Вернуть', name: 'detailsReturn', desc: '', args: []);
  }

  /// `PDF зарплаты`
  String get detailsPayrollPdf {
    return Intl.message(
      'PDF зарплаты',
      name: 'detailsPayrollPdf',
      desc: '',
      args: [],
    );
  }

  /// `PDF смен`
  String get detailsShiftsPdf {
    return Intl.message(
      'PDF смен',
      name: 'detailsShiftsPdf',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось загрузить данные`
  String get detailsLoadFailed {
    return Intl.message(
      'Не удалось загрузить данные',
      name: 'detailsLoadFailed',
      desc: '',
      args: [],
    );
  }

  /// `Выезд — на месте`
  String get tripHeroTimes {
    return Intl.message(
      'Выезд — на месте',
      name: 'tripHeroTimes',
      desc: '',
      args: [],
    );
  }

  /// `{p0} из {p1} мест`
  String tripSeatsTaken(Object p0, Object p1) {
    return Intl.message(
      '$p0 из $p1 мест',
      name: 'tripSeatsTaken',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `ещё {p0}`
  String tripPassengersMore(Object p0) {
    return Intl.message(
      'ещё $p0',
      name: 'tripPassengersMore',
      desc: '',
      args: [p0],
    );
  }

  /// `Перетащите, чтобы изменить порядок остановок`
  String get tripStopDragHint {
    return Intl.message(
      'Перетащите, чтобы изменить порядок остановок',
      name: 'tripStopDragHint',
      desc: '',
      args: [],
    );
  }

  /// `{p0, plural, one{{p0} место} few{{p0} места} many{{p0} мест} other{{p0} места}}`
  String vehicleSeats(num p0) {
    return Intl.plural(
      p0,
      one: '$p0 место',
      few: '$p0 места',
      many: '$p0 мест',
      other: '$p0 места',
      name: 'vehicleSeats',
      desc: '',
      args: [p0],
    );
  }

  /// `Обычный выезд`
  String get tripSeriesHeroTime {
    return Intl.message(
      'Обычный выезд',
      name: 'tripSeriesHeroTime',
      desc: '',
      args: [],
    );
  }

  /// `Действует`
  String get tripValidity {
    return Intl.message('Действует', name: 'tripValidity', desc: '', args: []);
  }

  /// `Нажмите на день, чтобы включить его; на время — чтобы задать своё`
  String get tripSeriesTilesHint {
    return Intl.message(
      'Нажмите на день, чтобы включить его; на время — чтобы задать своё',
      name: 'tripSeriesTilesHint',
      desc: '',
      args: [],
    );
  }

  /// `нет рейса`
  String get tripSeriesDayOff {
    return Intl.message(
      'нет рейса',
      name: 'tripSeriesDayOff',
      desc: '',
      args: [],
    );
  }

  /// `Выезд в {p0}`
  String tripSeriesLeavesAt(Object p0) {
    return Intl.message(
      'Выезд в $p0',
      name: 'tripSeriesLeavesAt',
      desc: '',
      args: [p0],
    );
  }

  /// `Время показано для обычного выезда; в другие дни сдвигается вместе с ним.`
  String get tripSeriesStopsShiftHint {
    return Intl.message(
      'Время показано для обычного выезда; в другие дни сдвигается вместе с ним.',
      name: 'tripSeriesStopsShiftHint',
      desc: '',
      args: [],
    );
  }

  /// `Рейсы создаются в дни их смен`
  String get tripPlanHeroHint {
    return Intl.message(
      'Рейсы создаются в дни их смен',
      name: 'tripPlanHeroHint',
      desc: '',
      args: [],
    );
  }

  /// `{p0, plural, one{{p0} смена} few{{p0} смены} many{{p0} смен} other{{p0} смены}}`
  String tripPlanShiftsCount(num p0) {
    return Intl.plural(
      p0,
      one: '$p0 смена',
      few: '$p0 смены',
      many: '$p0 смен',
      other: '$p0 смены',
      name: 'tripPlanShiftsCount',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0, plural, one{{p0} поездка} few{{p0} поездки} many{{p0} поездок} other{{p0} поездки}}`
  String tripPlanJourneysCount(num p0) {
    return Intl.plural(
      p0,
      one: '$p0 поездка',
      few: '$p0 поездки',
      many: '$p0 поездок',
      other: '$p0 поездки',
      name: 'tripPlanJourneysCount',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0, plural, one{{p0} остановка} few{{p0} остановки} many{{p0} остановок} other{{p0} остановки}}`
  String tripStopsCount(num p0) {
    return Intl.plural(
      p0,
      one: '$p0 остановка',
      few: '$p0 остановки',
      many: '$p0 остановок',
      other: '$p0 остановки',
      name: 'tripStopsCount',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0, plural, one{цикл {p0} день} few{цикл {p0} дня} many{цикл {p0} дней} other{цикл {p0} дня}}`
  String tripPlanCycleDays(num p0) {
    return Intl.plural(
      p0,
      one: 'цикл $p0 день',
      few: 'цикл $p0 дня',
      many: 'цикл $p0 дней',
      other: 'цикл $p0 дня',
      name: 'tripPlanCycleDays',
      desc: '',
      args: [p0],
    );
  }

  /// `Название довоза`
  String get tripPlanName {
    return Intl.message(
      'Название довоза',
      name: 'tripPlanName',
      desc: '',
      args: [],
    );
  }

  /// `на {p0}`
  String tripPlanOnDate(Object p0) {
    return Intl.message('на $p0', name: 'tripPlanOnDate', desc: '', args: [p0]);
  }

  /// `{p0} из {p1} чел.`
  String tripPlanGroupPartial(Object p0, Object p1) {
    return Intl.message(
      '$p0 из $p1 чел.',
      name: 'tripPlanGroupPartial',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Такой сотрудник в рейс не попадёт.`
  String get tripPlanWithoutStopOne {
    return Intl.message(
      'Такой сотрудник в рейс не попадёт.',
      name: 'tripPlanWithoutStopOne',
      desc: '',
      args: [],
    );
  }

  /// `Такие сотрудники в рейс не попадут.`
  String get tripPlanWithoutStopMany {
    return Intl.message(
      'Такие сотрудники в рейс не попадут.',
      name: 'tripPlanWithoutStopMany',
      desc: '',
      args: [],
    );
  }

  /// `Смены и поездки`
  String get tripPlanShiftsJourneys {
    return Intl.message(
      'Смены и поездки',
      name: 'tripPlanShiftsJourneys',
      desc: '',
      args: [],
    );
  }

  /// `Настроить`
  String get tripPlanSetup {
    return Intl.message('Настроить', name: 'tripPlanSetup', desc: '', args: []);
  }

  /// `Поездка выключена`
  String get tripPlanLegOff {
    return Intl.message(
      'Поездка выключена',
      name: 'tripPlanLegOff',
      desc: '',
      args: [],
    );
  }

  /// `{p0} · выезд {p1}`
  String tripPlanLegLeaves(Object p0, Object p1) {
    return Intl.message(
      '$p0 · выезд $p1',
      name: 'tripPlanLegLeaves',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Создать довоз`
  String get tripPlanCreate {
    return Intl.message(
      'Создать довоз',
      name: 'tripPlanCreate',
      desc: '',
      args: [],
    );
  }

  /// `Проверьте поездку смены «{p0}»: время не подходит.`
  String tripPlanCheckLeg(Object p0) {
    return Intl.message(
      'Проверьте поездку смены «$p0»: время не подходит.',
      name: 'tripPlanCheckLeg',
      desc: '',
      args: [p0],
    );
  }

  /// `Выбрать`
  String get tripPlanShiftsChoose {
    return Intl.message(
      'Выбрать',
      name: 'tripPlanShiftsChoose',
      desc: '',
      args: [],
    );
  }

  /// `Название смены`
  String get tripPlanShiftSearch {
    return Intl.message(
      'Название смены',
      name: 'tripPlanShiftSearch',
      desc: '',
      args: [],
    );
  }

  /// `Других смен нет`
  String get tripPlanNoMoreShifts {
    return Intl.message(
      'Других смен нет',
      name: 'tripPlanNoMoreShifts',
      desc: '',
      args: [],
    );
  }

  /// `Все смены этого места работы уже в довозе.`
  String get tripPlanNoMoreShiftsHint {
    return Intl.message(
      'Все смены этого места работы уже в довозе.',
      name: 'tripPlanNoMoreShiftsHint',
      desc: '',
      args: [],
    );
  }

  /// `Получатели`
  String get announcementRecipientsTitle {
    return Intl.message(
      'Получатели',
      name: 'announcementRecipientsTitle',
      desc: '',
      args: [],
    );
  }

  /// `Показать всех`
  String get announcementShowAll {
    return Intl.message(
      'Показать всех',
      name: 'announcementShowAll',
      desc: '',
      args: [],
    );
  }

  /// `Убрать`
  String get announcementRemoveRecipient {
    return Intl.message(
      'Убрать',
      name: 'announcementRemoveRecipient',
      desc: '',
      args: [],
    );
  }

  /// `Добавить к зарплате`
  String get additionAction {
    return Intl.message(
      'Добавить к зарплате',
      name: 'additionAction',
      desc: '',
      args: [],
    );
  }

  /// `доплата`
  String get additionShort {
    return Intl.message('доплата', name: 'additionShort', desc: '', args: []);
  }

  /// `Вычеты и доплаты за {p0}`
  String adjustmentsFor(Object p0) {
    return Intl.message(
      'Вычеты и доплаты за $p0',
      name: 'adjustmentsFor',
      desc: '',
      args: [p0],
    );
  }

  /// `Отменить доплату?`
  String get additionCancelTitle {
    return Intl.message(
      'Отменить доплату?',
      name: 'additionCancelTitle',
      desc: '',
      args: [],
    );
  }

  /// `{p0} Kč уйдут из зарплаты за {p1}. Сотрудник получит уведомление.`
  String additionCancelText(Object p0, Object p1) {
    return Intl.message(
      '$p0 Kč уйдут из зарплаты за $p1. Сотрудник получит уведомление.',
      name: 'additionCancelText',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Сумма добавлена к зарплате`
  String get additionSaved {
    return Intl.message(
      'Сумма добавлена к зарплате',
      name: 'additionSaved',
      desc: '',
      args: [],
    );
  }

  /// `Доплата отменена`
  String get additionCancelled {
    return Intl.message(
      'Доплата отменена',
      name: 'additionCancelled',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось добавить сумму`
  String get additionSaveFailed {
    return Intl.message(
      'Не удалось добавить сумму',
      name: 'additionSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось отменить доплату`
  String get additionCancelFailed {
    return Intl.message(
      'Не удалось отменить доплату',
      name: 'additionCancelFailed',
      desc: '',
      args: [],
    );
  }

  /// `Доплата к зарплате`
  String get additionTitle {
    return Intl.message(
      'Доплата к зарплате',
      name: 'additionTitle',
      desc: '',
      args: [],
    );
  }

  /// `К зарплате за`
  String get additionMonth {
    return Intl.message(
      'К зарплате за',
      name: 'additionMonth',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудник увидит: «Добавлено администратором +{p0} Kč»`
  String additionEmployeeSees(Object p0) {
    return Intl.message(
      'Сотрудник увидит: «Добавлено администратором +$p0 Kč»',
      name: 'additionEmployeeSees',
      desc: '',
      args: [p0],
    );
  }

  /// `Добавить {p0} Kč`
  String additionSubmit(Object p0) {
    return Intl.message(
      'Добавить $p0 Kč',
      name: 'additionSubmit',
      desc: '',
      args: [p0],
    );
  }

  /// `Добавить`
  String get additionSubmitEmpty {
    return Intl.message(
      'Добавить',
      name: 'additionSubmitEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Добавлено администратором`
  String get additionByAdmin {
    return Intl.message(
      'Добавлено администратором',
      name: 'additionByAdmin',
      desc: '',
      args: [],
    );
  }

  /// `К зарплате добавлена сумма`
  String get notificationSalaryAdded {
    return Intl.message(
      'К зарплате добавлена сумма',
      name: 'notificationSalaryAdded',
      desc: '',
      args: [],
    );
  }

  /// `Доплата к зарплате отменена`
  String get notificationSalaryAdditionCancelled {
    return Intl.message(
      'Доплата к зарплате отменена',
      name: 'notificationSalaryAdditionCancelled',
      desc: '',
      args: [],
    );
  }

  /// `доплаты {p0}`
  String detailsAdditions(Object p0) {
    return Intl.message(
      'доплаты $p0',
      name: 'detailsAdditions',
      desc: '',
      args: [p0],
    );
  }

  /// `Неизвестный вид изменения зарплаты`
  String get deductionInvalidKind {
    return Intl.message(
      'Неизвестный вид изменения зарплаты',
      name: 'deductionInvalidKind',
      desc: '',
      args: [],
    );
  }

  /// `Доплаты`
  String get detailsAdded {
    return Intl.message('Доплаты', name: 'detailsAdded', desc: '', args: []);
  }

  /// `Сервер не понял запрос приложения. Обновите приложение.`
  String get liveMessageInvalid {
    return Intl.message(
      'Сервер не понял запрос приложения. Обновите приложение.',
      name: 'liveMessageInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Неверная область карты`
  String get mapAreaInvalid {
    return Intl.message(
      'Неверная область карты',
      name: 'mapAreaInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Геолокация отправляется слишком часто, следующая уйдёт через пару секунд`
  String get locationTooOften {
    return Intl.message(
      'Геолокация отправляется слишком часто, следующая уйдёт через пару секунд',
      name: 'locationTooOften',
      desc: '',
      args: [],
    );
  }

  /// `Пока вы редактировали, эти данные кто-то изменил. Откройте их снова и повторите изменения.`
  String get recordChanged {
    return Intl.message(
      'Пока вы редактировали, эти данные кто-то изменил. Откройте их снова и повторите изменения.',
      name: 'recordChanged',
      desc: '',
      args: [],
    );
  }

  /// `Назначена дата выплаты`
  String get notificationPaymentDateSet {
    return Intl.message(
      'Назначена дата выплаты',
      name: 'notificationPaymentDateSet',
      desc: '',
      args: [],
    );
  }

  /// `Дата выплаты отменена`
  String get notificationPaymentDateRemoved {
    return Intl.message(
      'Дата выплаты отменена',
      name: 'notificationPaymentDateRemoved',
      desc: '',
      args: [],
    );
  }

  /// `Общие выходные`
  String get commonDaysOff {
    return Intl.message(
      'Общие выходные',
      name: 'commonDaysOff',
      desc: '',
      args: [],
    );
  }

  /// `Дни без смен по циклу для всех, мест работы или отдельных сотрудников`
  String get commonDaysOffHint {
    return Intl.message(
      'Дни без смен по циклу для всех, мест работы или отдельных сотрудников',
      name: 'commonDaysOffHint',
      desc: '',
      args: [],
    );
  }

  /// `Добавить выходной`
  String get commonDayOffAdd {
    return Intl.message(
      'Добавить выходной',
      name: 'commonDayOffAdd',
      desc: '',
      args: [],
    );
  }

  /// `Общих выходных пока нет`
  String get commonDaysOffEmpty {
    return Intl.message(
      'Общих выходных пока нет',
      name: 'commonDaysOffEmpty',
      desc: '',
      args: [],
    );
  }

  /// `Общий выходной`
  String get commonDayOffTitle {
    return Intl.message(
      'Общий выходной',
      name: 'commonDayOffTitle',
      desc: '',
      args: [],
    );
  }

  /// `Дни`
  String get commonDayOffDays {
    return Intl.message('Дни', name: 'commonDayOffDays', desc: '', args: []);
  }

  /// `{p0, plural, one{{p0} день. Для одного дня выберите только его.} few{{p0} дня. Для одного дня выберите только его.} many{{p0} дней. Для одного дня выберите только его.} other{{p0} дня. Для одного дня выберите только его.}}`
  String commonDayOffDaysHint(num p0) {
    return Intl.plural(
      p0,
      one: '$p0 день. Для одного дня выберите только его.',
      few: '$p0 дня. Для одного дня выберите только его.',
      many: '$p0 дней. Для одного дня выберите только его.',
      other: '$p0 дня. Для одного дня выберите только его.',
      name: 'commonDayOffDaysHint',
      desc: '',
      args: [p0],
    );
  }

  /// `Кому`
  String get commonDayOffWho {
    return Intl.message('Кому', name: 'commonDayOffWho', desc: '', args: []);
  }

  /// `Всем`
  String get commonDayOffForAll {
    return Intl.message('Всем', name: 'commonDayOffForAll', desc: '', args: []);
  }

  /// `Местам работы`
  String get commonDayOffForWorkplaces {
    return Intl.message(
      'Местам работы',
      name: 'commonDayOffForWorkplaces',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудникам`
  String get commonDayOffForPeople {
    return Intl.message(
      'Сотрудникам',
      name: 'commonDayOffForPeople',
      desc: '',
      args: [],
    );
  }

  /// `Добавить место работы`
  String get commonDayOffAddWorkplace {
    return Intl.message(
      'Добавить место работы',
      name: 'commonDayOffAddWorkplace',
      desc: '',
      args: [],
    );
  }

  /// `Убрать {p0}`
  String commonDayOffRemove(Object p0) {
    return Intl.message(
      'Убрать $p0',
      name: 'commonDayOffRemove',
      desc: '',
      args: [p0],
    );
  }

  /// `Оплачивается`
  String get commonDayOffPaidTitle {
    return Intl.message(
      'Оплачивается',
      name: 'commonDayOffPaidTitle',
      desc: '',
      args: [],
    );
  }

  /// `По часам — оплачиваются часы смены этого дня по графику. Фиксированная оплата не меняется.`
  String get commonDayOffPaidHelp {
    return Intl.message(
      'По часам — оплачиваются часы смены этого дня по графику. Фиксированная оплата не меняется.',
      name: 'commonDayOffPaidHelp',
      desc: '',
      args: [],
    );
  }

  /// `Без оплаты часы не начисляются, а фиксированная оплата уменьшается на эти дни.`
  String get commonDayOffUnpaidHelp {
    return Intl.message(
      'Без оплаты часы не начисляются, а фиксированная оплата уменьшается на эти дни.',
      name: 'commonDayOffUnpaidHelp',
      desc: '',
      args: [],
    );
  }

  /// `Смены по циклу в эти дни не назначаются, рейсы развозки на них убираются. Смена, назначенная человеку на этот день вручную, остаётся — так оставляют дежурных.`
  String get commonDayOffInfo {
    return Intl.message(
      'Смены по циклу в эти дни не назначаются, рейсы развозки на них убираются. Смена, назначенная человеку на этот день вручную, остаётся — так оставляют дежурных.',
      name: 'commonDayOffInfo',
      desc: '',
      args: [],
    );
  }

  /// `все сотрудники`
  String get commonDayOffEveryone {
    return Intl.message(
      'все сотрудники',
      name: 'commonDayOffEveryone',
      desc: '',
      args: [],
    );
  }

  /// `{p0, plural, one{{p0} сотрудник} few{{p0} сотрудника} many{{p0} сотрудников} other{{p0} сотрудника}}`
  String commonDayOffPeople(num p0) {
    return Intl.plural(
      p0,
      one: '$p0 сотрудник',
      few: '$p0 сотрудника',
      many: '$p0 сотрудников',
      other: '$p0 сотрудника',
      name: 'commonDayOffPeople',
      desc: '',
      args: [p0],
    );
  }

  /// `оплачивается`
  String get commonDayOffPaid {
    return Intl.message(
      'оплачивается',
      name: 'commonDayOffPaid',
      desc: '',
      args: [],
    );
  }

  /// `не оплачивается`
  String get commonDayOffUnpaid {
    return Intl.message(
      'не оплачивается',
      name: 'commonDayOffUnpaid',
      desc: '',
      args: [],
    );
  }

  /// `Общий выходной: {p0} · {p1}`
  String commonDayOffLine(Object p0, Object p1) {
    return Intl.message(
      'Общий выходной: $p0 · $p1',
      name: 'commonDayOffLine',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Общий выходной · {p0}`
  String commonDayOffStatus(Object p0) {
    return Intl.message(
      'Общий выходной · $p0',
      name: 'commonDayOffStatus',
      desc: '',
      args: [p0],
    );
  }

  /// `Выходной сохранён`
  String get commonDayOffSaved {
    return Intl.message(
      'Выходной сохранён',
      name: 'commonDayOffSaved',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось сохранить выходной`
  String get commonDayOffSaveFailed {
    return Intl.message(
      'Не удалось сохранить выходной',
      name: 'commonDayOffSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Удалить общий выходной?`
  String get commonDayOffDeleteTitle {
    return Intl.message(
      'Удалить общий выходной?',
      name: 'commonDayOffDeleteTitle',
      desc: '',
      args: [],
    );
  }

  /// `«{p0}» будет удалён, смены по циклу в эти дни вернутся.`
  String commonDayOffDeleteText(Object p0) {
    return Intl.message(
      '«$p0» будет удалён, смены по циклу в эти дни вернутся.',
      name: 'commonDayOffDeleteText',
      desc: '',
      args: [p0],
    );
  }

  /// `Выходной удалён`
  String get commonDayOffDeleted {
    return Intl.message(
      'Выходной удалён',
      name: 'commonDayOffDeleted',
      desc: '',
      args: [],
    );
  }

  /// `Не удалось удалить выходной`
  String get commonDayOffDeleteFailed {
    return Intl.message(
      'Не удалось удалить выходной',
      name: 'commonDayOffDeleteFailed',
      desc: '',
      args: [],
    );
  }

  /// `Укажите название выходного`
  String get dayOffNameRequired {
    return Intl.message(
      'Укажите название выходного',
      name: 'dayOffNameRequired',
      desc: '',
      args: [],
    );
  }

  /// `Проверьте даты: «По» не раньше «С» и не дальше года от неё`
  String get dayOffDatesInvalid {
    return Intl.message(
      'Проверьте даты: «По» не раньше «С» и не дальше года от неё',
      name: 'dayOffDatesInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Выберите, для кого выходной: для всех, мест работы или сотрудников`
  String get dayOffAudienceRequired {
    return Intl.message(
      'Выберите, для кого выходной: для всех, мест работы или сотрудников',
      name: 'dayOffAudienceRequired',
      desc: '',
      args: [],
    );
  }

  /// `Этот выходной уже удалён`
  String get dayOffNotFound {
    return Intl.message(
      'Этот выходной уже удалён',
      name: 'dayOffNotFound',
      desc: '',
      args: [],
    );
  }

  /// `Ставка за сверхчас`
  String get shiftTypeOvertimeRate {
    return Intl.message(
      'Ставка за сверхчас',
      name: 'shiftTypeOvertimeRate',
      desc: '',
      args: [],
    );
  }

  /// `Пусто — сверхчасы оплачиваются по ставке сотрудника. Сотруднику с фиксированной оплатой сверхчасы на этой смене можно назначить только со ставкой. Новая ставка действует для сверхчасов, назначенных после сохранения.`
  String get shiftTypeOvertimeRateHelp {
    return Intl.message(
      'Пусто — сверхчасы оплачиваются по ставке сотрудника. Сотруднику с фиксированной оплатой сверхчасы на этой смене можно назначить только со ставкой. Новая ставка действует для сверхчасов, назначенных после сохранения.',
      name: 'shiftTypeOvertimeRateHelp',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудник получает фиксированную оплату: укажите ставку за сверхчас`
  String get overtimeRateRequired {
    return Intl.message(
      'Сотрудник получает фиксированную оплату: укажите ставку за сверхчас',
      name: 'overtimeRateRequired',
      desc: '',
      args: [],
    );
  }

  /// `Ставка — сумма от 0 до 999 999,99`
  String get overtimeRateInvalid {
    return Intl.message(
      'Ставка — сумма от 0 до 999 999,99',
      name: 'overtimeRateInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Сверхчасы смене`
  String get shiftDayOvertime {
    return Intl.message(
      'Сверхчасы смене',
      name: 'shiftDayOvertime',
      desc: '',
      args: [],
    );
  }

  /// `Всем, кто работает эту смену в выбранный день`
  String get shiftDayOvertimeHint {
    return Intl.message(
      'Всем, кто работает эту смену в выбранный день',
      name: 'shiftDayOvertimeHint',
      desc: '',
      args: [],
    );
  }

  /// `Выберите тип смены — появятся её сотрудники.`
  String get shiftDayPickShift {
    return Intl.message(
      'Выберите тип смены — появятся её сотрудники.',
      name: 'shiftDayPickShift',
      desc: '',
      args: [],
    );
  }

  /// `Каждому`
  String get shiftDayEach {
    return Intl.message('Каждому', name: 'shiftDayEach', desc: '', args: []);
  }

  /// `У смены «{p0}» — {p1} Kč/ч. Здесь ставка меняется только для этих сверхчасов, сам тип смены остаётся прежним.`
  String shiftDayRateHint(Object p0, Object p1) {
    return Intl.message(
      'У смены «$p0» — $p1 Kč/ч. Здесь ставка меняется только для этих сверхчасов, сам тип смены остаётся прежним.',
      name: 'shiftDayRateHint',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `У смены нет ставки за сверхчас: пусто — каждому по его ставке.`
  String get shiftDayRateEmptyHint {
    return Intl.message(
      'У смены нет ставки за сверхчас: пусто — каждому по его ставке.',
      name: 'shiftDayRateEmptyHint',
      desc: '',
      args: [],
    );
  }

  /// `Вернуть ставку смены`
  String get shiftDayRateReset {
    return Intl.message(
      'Вернуть ставку смены',
      name: 'shiftDayRateReset',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудники смены · {p0} из {p1}`
  String shiftDayPeopleCount(Object p0, Object p1) {
    return Intl.message(
      'Сотрудники смены · $p0 из $p1',
      name: 'shiftDayPeopleCount',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `В этот день смену никто не работает.`
  String get shiftDayNobody {
    return Intl.message(
      'В этот день смену никто не работает.',
      name: 'shiftDayNobody',
      desc: '',
      args: [],
    );
  }

  /// `Выбрать всех`
  String get shiftDayCheckAll {
    return Intl.message(
      'Выбрать всех',
      name: 'shiftDayCheckAll',
      desc: '',
      args: [],
    );
  }

  /// `Снять все`
  String get shiftDayUncheckAll {
    return Intl.message(
      'Снять все',
      name: 'shiftDayUncheckAll',
      desc: '',
      args: [],
    );
  }

  /// `Показать всех {p0}`
  String shiftDayShowAll(Object p0) {
    return Intl.message(
      'Показать всех $p0',
      name: 'shiftDayShowAll',
      desc: '',
      args: [p0],
    );
  }

  /// `Нажмите на ставку, чтобы изменить оплату одному сотруднику. Кто в этот день на больничном или в отпуске, в список не попадает.`
  String get shiftDayPeopleHint {
    return Intl.message(
      'Нажмите на ставку, чтобы изменить оплату одному сотруднику. Кто в этот день на больничном или в отпуске, в список не попадает.',
      name: 'shiftDayPeopleHint',
      desc: '',
      args: [],
    );
  }

  /// `Нет ставки`
  String get shiftDayNoRate {
    return Intl.message(
      'Нет ставки',
      name: 'shiftDayNoRate',
      desc: '',
      args: [],
    );
  }

  /// `Ставка: {p0}`
  String shiftDayOwnRateTitle(Object p0) {
    return Intl.message(
      'Ставка: $p0',
      name: 'shiftDayOwnRateTitle',
      desc: '',
      args: [p0],
    );
  }

  /// `Только для этих сверхчасов этого сотрудника.`
  String get shiftDayOwnRateHint {
    return Intl.message(
      'Только для этих сверхчасов этого сотрудника.',
      name: 'shiftDayOwnRateHint',
      desc: '',
      args: [],
    );
  }

  /// `Как у всех`
  String get shiftDayOwnRateClear {
    return Intl.message(
      'Как у всех',
      name: 'shiftDayOwnRateClear',
      desc: '',
      args: [],
    );
  }

  /// `{p0, plural, one{Назначить {p0} сотруднику} few{Назначить {p0} сотрудникам} many{Назначить {p0} сотрудникам} other{Назначить {p0} сотрудникам}}`
  String shiftDayAssign(num p0) {
    return Intl.plural(
      p0,
      one: 'Назначить $p0 сотруднику',
      few: 'Назначить $p0 сотрудникам',
      many: 'Назначить $p0 сотрудникам',
      other: 'Назначить $p0 сотрудникам',
      name: 'shiftDayAssign',
      desc: '',
      args: [p0],
    );
  }

  /// `Сверхчасы назначены: {p0}`
  String shiftDayAssigned(Object p0) {
    return Intl.message(
      'Сверхчасы назначены: $p0',
      name: 'shiftDayAssigned',
      desc: '',
      args: [p0],
    );
  }

  /// `Не удалось назначить сверхчасы`
  String get shiftDayAssignFailed {
    return Intl.message(
      'Не удалось назначить сверхчасы',
      name: 'shiftDayAssignFailed',
      desc: '',
      args: [],
    );
  }

  /// `Выберите хотя бы одного сотрудника`
  String get shiftDayPeopleRequired {
    return Intl.message(
      'Выберите хотя бы одного сотрудника',
      name: 'shiftDayPeopleRequired',
      desc: '',
      args: [],
    );
  }

  /// `Состав смены изменился. Откройте список заново`
  String get shiftDayPeopleChanged {
    return Intl.message(
      'Состав смены изменился. Откройте список заново',
      name: 'shiftDayPeopleChanged',
      desc: '',
      args: [],
    );
  }

  /// `Вычет или доплата группе`
  String get salaryGroupAction {
    return Intl.message(
      'Вычет или доплата группе',
      name: 'salaryGroupAction',
      desc: '',
      args: [],
    );
  }

  /// `Вычет у группы`
  String get salaryGroupDeductionTitle {
    return Intl.message(
      'Вычет у группы',
      name: 'salaryGroupDeductionTitle',
      desc: '',
      args: [],
    );
  }

  /// `Доплата группе`
  String get salaryGroupAdditionTitle {
    return Intl.message(
      'Доплата группе',
      name: 'salaryGroupAdditionTitle',
      desc: '',
      args: [],
    );
  }

  /// `Одна сумма каждому · {p0}`
  String salaryGroupSubtitle(Object p0) {
    return Intl.message(
      'Одна сумма каждому · $p0',
      name: 'salaryGroupSubtitle',
      desc: '',
      args: [p0],
    );
  }

  /// `Вычет`
  String get salaryGroupDeduction {
    return Intl.message(
      'Вычет',
      name: 'salaryGroupDeduction',
      desc: '',
      args: [],
    );
  }

  /// `Доплата`
  String get salaryGroupAddition {
    return Intl.message(
      'Доплата',
      name: 'salaryGroupAddition',
      desc: '',
      args: [],
    );
  }

  /// `Кому`
  String get salaryGroupWho {
    return Intl.message('Кому', name: 'salaryGroupWho', desc: '', args: []);
  }

  /// `Всем сотрудникам`
  String get salaryGroupAll {
    return Intl.message(
      'Всем сотрудникам',
      name: 'salaryGroupAll',
      desc: '',
      args: [],
    );
  }

  /// `Отдельным сотрудникам`
  String get salaryGroupUsers {
    return Intl.message(
      'Отдельным сотрудникам',
      name: 'salaryGroupUsers',
      desc: '',
      args: [],
    );
  }

  /// `Сумма каждому`
  String get salaryGroupAmount {
    return Intl.message(
      'Сумма каждому',
      name: 'salaryGroupAmount',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудников`
  String get salaryGroupPeople {
    return Intl.message(
      'Сотрудников',
      name: 'salaryGroupPeople',
      desc: '',
      args: [],
    );
  }

  /// `Всего`
  String get salaryGroupTotal {
    return Intl.message('Всего', name: 'salaryGroupTotal', desc: '', args: []);
  }

  /// `Считаем сотрудников…`
  String get salaryGroupReading {
    return Intl.message(
      'Считаем сотрудников…',
      name: 'salaryGroupReading',
      desc: '',
      args: [],
    );
  }

  /// `{p0} и ещё {p1}.`
  String salaryGroupNamesMore(Object p0, Object p1) {
    return Intl.message(
      '$p0 и ещё $p1.',
      name: 'salaryGroupNamesMore',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `У {p0} зарплата уже выплачена — их это не коснётся.`
  String salaryGroupClosedSome(Object p0) {
    return Intl.message(
      'У $p0 зарплата уже выплачена — их это не коснётся.',
      name: 'salaryGroupClosedSome',
      desc: '',
      args: [p0],
    );
  }

  /// `Ни у кого из группы зарплату за этот месяц уже нельзя изменить`
  String get salaryGroupClosed {
    return Intl.message(
      'Ни у кого из группы зарплату за этот месяц уже нельзя изменить',
      name: 'salaryGroupClosed',
      desc: '',
      args: [],
    );
  }

  /// `Выберите группу: место работы, смену с датой или сотрудников`
  String get salaryGroupRequired {
    return Intl.message(
      'Выберите группу: место работы, смену с датой или сотрудников',
      name: 'salaryGroupRequired',
      desc: '',
      args: [],
    );
  }

  /// `Каждому сотруднику создаётся свой вычет: его можно отменить у одного человека, как обычный. Кому зарплата за этот месяц уже выплачена, тех вычет не коснётся.`
  String get salaryGroupHintDeduction {
    return Intl.message(
      'Каждому сотруднику создаётся свой вычет: его можно отменить у одного человека, как обычный. Кому зарплата за этот месяц уже выплачена, тех вычет не коснётся.',
      name: 'salaryGroupHintDeduction',
      desc: '',
      args: [],
    );
  }

  /// `Каждому сотруднику создаётся своя доплата: её можно отменить у одного человека, как обычную. Кому зарплата за этот месяц уже выплачена, тех доплата не коснётся.`
  String get salaryGroupHintAddition {
    return Intl.message(
      'Каждому сотруднику создаётся своя доплата: её можно отменить у одного человека, как обычную. Кому зарплата за этот месяц уже выплачена, тех доплата не коснётся.',
      name: 'salaryGroupHintAddition',
      desc: '',
      args: [],
    );
  }

  /// `{p0, plural, one{Вычесть у {p0} сотрудника} few{Вычесть у {p0} сотрудников} many{Вычесть у {p0} сотрудников} other{Вычесть у {p0} сотрудника}}`
  String salaryGroupSubmitDeduction(num p0) {
    return Intl.plural(
      p0,
      one: 'Вычесть у $p0 сотрудника',
      few: 'Вычесть у $p0 сотрудников',
      many: 'Вычесть у $p0 сотрудников',
      other: 'Вычесть у $p0 сотрудника',
      name: 'salaryGroupSubmitDeduction',
      desc: '',
      args: [p0],
    );
  }

  /// `{p0, plural, one{Добавить {p0} сотруднику} few{Добавить {p0} сотрудникам} many{Добавить {p0} сотрудникам} other{Добавить {p0} сотрудникам}}`
  String salaryGroupSubmitAddition(num p0) {
    return Intl.plural(
      p0,
      one: 'Добавить $p0 сотруднику',
      few: 'Добавить $p0 сотрудникам',
      many: 'Добавить $p0 сотрудникам',
      other: 'Добавить $p0 сотрудникам',
      name: 'salaryGroupSubmitAddition',
      desc: '',
      args: [p0],
    );
  }

  /// `Зарплата изменена у {p0}`
  String salaryGroupSaved(Object p0) {
    return Intl.message(
      'Зарплата изменена у $p0',
      name: 'salaryGroupSaved',
      desc: '',
      args: [p0],
    );
  }

  /// `Зарплата изменена у {p0}; у {p1} уже выплачена`
  String salaryGroupSavedSkipped(Object p0, Object p1) {
    return Intl.message(
      'Зарплата изменена у $p0; у $p1 уже выплачена',
      name: 'salaryGroupSavedSkipped',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Не удалось изменить зарплату группы`
  String get salaryGroupSaveFailed {
    return Intl.message(
      'Не удалось изменить зарплату группы',
      name: 'salaryGroupSaveFailed',
      desc: '',
      args: [],
    );
  }

  /// `Фиксированная оплата {p0} Kč/мес. · за {p1} из {p2} дн.`
  String payrollFixedPay(Object p0, Object p1, Object p2) {
    return Intl.message(
      'Фиксированная оплата $p0 Kč/мес. · за $p1 из $p2 дн.',
      name: 'payrollFixedPay',
      desc: '',
      args: [p0, p1, p2],
    );
  }

  /// `{p0}, из них {p1} оплачиваемых выходных`
  String payrollPaidDaysOff(Object p0, Object p1) {
    return Intl.message(
      '$p0, из них $p1 оплачиваемых выходных',
      name: 'payrollPaidDaysOff',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Способ оплаты`
  String get userPayMode {
    return Intl.message(
      'Способ оплаты',
      name: 'userPayMode',
      desc: '',
      args: [],
    );
  }

  /// `По часам`
  String get userPayHourly {
    return Intl.message('По часам', name: 'userPayHourly', desc: '', args: []);
  }

  /// `Фиксированная`
  String get userPayFixed {
    return Intl.message(
      'Фиксированная',
      name: 'userPayFixed',
      desc: '',
      args: [],
    );
  }

  /// `Сумма до налогов. За неполный месяц — по дням. Сверхчасы — по ставке смены.`
  String get userFixedPayHint {
    return Intl.message(
      'Сумма до налогов. За неполный месяц — по дням. Сверхчасы — по ставке смены.',
      name: 'userFixedPayHint',
      desc: '',
      args: [],
    );
  }

  /// `Период`
  String get periodTitle {
    return Intl.message('Период', name: 'periodTitle', desc: '', args: []);
  }

  /// `Месяц`
  String get periodByMonth {
    return Intl.message('Месяц', name: 'periodByMonth', desc: '', args: []);
  }

  /// `Период`
  String get periodByDates {
    return Intl.message('Период', name: 'periodByDates', desc: '', args: []);
  }

  /// `Предыдущий период`
  String get periodPrevious {
    return Intl.message(
      'Предыдущий период',
      name: 'periodPrevious',
      desc: '',
      args: [],
    );
  }

  /// `Следующий период`
  String get periodNext {
    return Intl.message(
      'Следующий период',
      name: 'periodNext',
      desc: '',
      args: [],
    );
  }

  /// `Выбрать даты`
  String get periodPickDates {
    return Intl.message(
      'Выбрать даты',
      name: 'periodPickDates',
      desc: '',
      args: [],
    );
  }

  /// `Период не может быть длиннее 366 дней`
  String get periodTooLong {
    return Intl.message(
      'Период не может быть длиннее 366 дней',
      name: 'periodTooLong',
      desc: '',
      args: [],
    );
  }

  /// `Неверный период`
  String get periodInvalid {
    return Intl.message(
      'Неверный период',
      name: 'periodInvalid',
      desc: '',
      args: [],
    );
  }

  /// `Вычеты, доплаты и дата выплаты — при выборе одного месяца`
  String get periodMonthOnlyActions {
    return Intl.message(
      'Вычеты, доплаты и дата выплаты — при выборе одного месяца',
      name: 'periodMonthOnlyActions',
      desc: '',
      args: [],
    );
  }

  /// `За {p0} общих выходных нет`
  String commonDaysOffNoneIn(Object p0) {
    return Intl.message(
      'За $p0 общих выходных нет',
      name: 'commonDaysOffNoneIn',
      desc: '',
      args: [p0],
    );
  }

  /// `Пусто — по ставке сотрудника.`
  String get overtimeRateEmptyHint {
    return Intl.message(
      'Пусто — по ставке сотрудника.',
      name: 'overtimeRateEmptyHint',
      desc: '',
      args: [],
    );
  }

  /// `Открыть страницу`
  String get workerScheduleOpen {
    return Intl.message(
      'Открыть страницу',
      name: 'workerScheduleOpen',
      desc: '',
      args: [],
    );
  }

  /// `Выбрать сотрудника`
  String get workerSchedulePick {
    return Intl.message(
      'Выбрать сотрудника',
      name: 'workerSchedulePick',
      desc: '',
      args: [],
    );
  }

  /// `Сотрудник не выбран`
  String get workerScheduleNobody {
    return Intl.message(
      'Сотрудник не выбран',
      name: 'workerScheduleNobody',
      desc: '',
      args: [],
    );
  }

  /// `{p0} смен · {p1} выходных`
  String workerScheduleSummary(Object p0, Object p1) {
    return Intl.message(
      '$p0 смен · $p1 выходных',
      name: 'workerScheduleSummary',
      desc: '',
      args: [p0, p1],
    );
  }

  /// `Выбранный день`
  String get workerScheduleDay {
    return Intl.message(
      'Выбранный день',
      name: 'workerScheduleDay',
      desc: '',
      args: [],
    );
  }

  /// `сегодня`
  String get workerScheduleToday {
    return Intl.message(
      'сегодня',
      name: 'workerScheduleToday',
      desc: '',
      args: [],
    );
  }

  /// `назначена вручную`
  String get workerScheduleAdded {
    return Intl.message(
      'назначена вручную',
      name: 'workerScheduleAdded',
      desc: '',
      args: [],
    );
  }

  /// `убрана вручную`
  String get workerScheduleRemoved {
    return Intl.message(
      'убрана вручную',
      name: 'workerScheduleRemoved',
      desc: '',
      args: [],
    );
  }

  /// `Неявка`
  String get workerScheduleNoShowChip {
    return Intl.message(
      'Неявка',
      name: 'workerScheduleNoShowChip',
      desc: '',
      args: [],
    );
  }

  /// `Доп. смена`
  String get workerScheduleExtraChip {
    return Intl.message(
      'Доп. смена',
      name: 'workerScheduleExtraChip',
      desc: '',
      args: [],
    );
  }

  /// `обед +{p0} мин`
  String workerScheduleLunch(Object p0) {
    return Intl.message(
      'обед +$p0 мин',
      name: 'workerScheduleLunch',
      desc: '',
      args: [p0],
    );
  }

  /// `Смена отработана`
  String get workerScheduleDone {
    return Intl.message(
      'Смена отработана',
      name: 'workerScheduleDone',
      desc: '',
      args: [],
    );
  }

  /// `Отсутствие`
  String get workerScheduleAbsenceShort {
    return Intl.message(
      'Отсутствие',
      name: 'workerScheduleAbsenceShort',
      desc: '',
      args: [],
    );
  }

  /// `Выберите сотрудника, чтобы увидеть его график.`
  String get workerScheduleEmpty {
    return Intl.message(
      'Выберите сотрудника, чтобы увидеть его график.',
      name: 'workerScheduleEmpty',
      desc: '',
      args: [],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'ru'),
      Locale.fromSubtags(languageCode: 'cs'),
      Locale.fromSubtags(languageCode: 'en'),
      Locale.fromSubtags(languageCode: 'uk'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<S> load(Locale locale) => S.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
