import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/models/nutrition.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/meal_ai.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    fit.resetAllData();
    fit.onboarded = true;
  });

  const item = '{"food":"Egg","grams":100,"kcal":143,"protein":12.6,"carbs":0.7,"fat":9.5,"meal":"lunch"}';

  AiDraftOption read(String extra, {bool day = false, Meal meal = Meal.lunch}) => resolveMealAi(
        parseMealAi('{"options":[{"name":"Eggs",$extra"items":[$item]}]}'),
        lang: 'en',
        meal: meal,
        slots: kDefaultMeals,
        day: day,
      ).single;

  MealAiBrief brief(bool day) => MealAiBrief(
        language: 'English',
        day: day,
        mealId: 'lunch',
        mealLabel: 'Lunch',
        slots: const [('breakfast', 'Breakfast'), ('lunch', 'Lunch')],
        kcal: 500,
        protein: 30,
        carbs: 50,
        fat: 15,
        options: 1,
      );

  test('the request asks for the steps and its own example reads back', () {
    final one = parseMealAi(buildMealAiPrompt(brief(false))).options.single;
    expect(one.steps['']!.length, 2);
    expect(one.minutes, 3);
    final day = parseMealAi(buildMealAiPrompt(brief(true))).options.single;
    expect(day.steps.keys, ['breakfast', 'lunch']);
  });

  test('steps come in as a list, as objects, as text or not at all', () {
    expect(read('"minutes":"10 min","steps":["1. Boil the eggs.","Peel them."],').steps[Meal.lunch],
        ['Boil the eggs.', 'Peel them.']);
    expect(read('"minutes":"10 min","steps":["Boil."],').minutes, 10);
    expect(read('"instructions":[{"step":1,"text":"Boil."},{"text":"Peel."}],').steps[Meal.lunch], ['Boil.', 'Peel.']);
    expect(read('"method":"1. Boil 2 eggs. 2. Peel them.",').steps[Meal.lunch], ['Boil 2 eggs.', 'Peel them.']);
    expect(read('').steps, isEmpty);
    expect(read('').items, hasLength(1));
  });

  test('curly quotes inside a step do not break a good answer', () {
    final o = read('"steps":["Cook until \u201cgolden\u201d."],');
    expect(o.items, hasLength(1));
    expect(o.steps[Meal.lunch]!.single, contains('golden'));
  });

  test('a full day keeps the steps of each meal', () {
    final o = read('"steps":{"breakfast":["Toast."],"lunch":["Boil."]},', day: true);
    expect(o.steps[Meal.breakfast], ['Toast.']);
    expect(o.steps[Meal.lunch], ['Boil.']);
  });

  test('a saved meal keeps its steps and logging it leaves them on that meal', () {
    final entry = read('').items.single.entry;
    final r = fit.saveRecipe('Eggs', [entry], steps: ['Boil.', '', ' 2. Peel. '], minutes: 10)!;
    expect(r.steps, ['Boil.', 'Peel.']);
    final added = fit.logRecipe(r, meal: Meal.lunch);
    expect(fit.guidesFor(Meal.lunch).single.steps, r.steps);
    expect(fit.guidesFor(Meal.dinner), isEmpty);
    fit.logRecipe(r, meal: Meal.lunch);
    expect(fit.guidesFor(Meal.lunch), hasLength(1));

    fit.persistNow();
    fit.loadFromStore();
    expect(fit.recipes.single.steps, ['Boil.', 'Peel.']);
    expect(fit.recipes.single.minutes, 10);
    expect(fit.guidesFor(Meal.lunch).single.minutes, 10);
    expect(added, isNotEmpty);

    fit.updateRecipe(r.id, r.items, steps: const []);
    expect(fit.recipes.single.steps, isEmpty);
  });

  test('a day plan keeps its steps when saved, copied and logged', () {
    final entry = read('').items.single.entry.copyWith(id: 'x');
    final plan = fit.saveMealPlan(
        MealPlan(id: '', name: 'Day', items: [entry], guides: const {'lunch': ['Boil.']}), const {});
    expect(MealPlan.fromJson(plan.toJson()).guides, {'lunch': ['Boil.']});
    expect(fit.duplicateMealPlan(plan.id)!.guides, plan.guides);
    fit.logPlanDay(plan);
    expect(fit.guidesFor(Meal.lunch).single.steps, ['Boil.']);
  });
}
