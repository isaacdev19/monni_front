import 'package:design_system/design_system.dart';
import 'package:design_system_example/src/section_title.dart';
import 'package:flutter/material.dart';

const _navItems = [
  MonniBottomNavItem(label: 'Inicio', icon: MonniIconGlyph.home),
  MonniBottomNavItem(label: 'Movimientos', icon: MonniIconGlyph.receipt),
  MonniBottomNavItem(label: 'Presupuesto', icon: MonniIconGlyph.chart),
  MonniBottomNavItem(label: 'Fijos', icon: MonniIconGlyph.calendar),
];

const _kindSegments = [
  MonniSegment(
    label: 'Gasto',
    glyph: MonniIconGlyph.arrowUp,
    tone: MonniSegmentTone.expense,
  ),
  MonniSegment(
    label: 'Ingreso',
    glyph: MonniIconGlyph.arrowDown,
    tone: MonniSegmentTone.income,
  ),
];

/// Every built component in each of its states.
class ComponentsPage extends StatelessWidget {
  /// Creates the page.
  const ComponentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = MonniColors.of(context);
    final caption = MonniTypography.bodySm.copyWith(color: c.text.secondary);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        const _Padded(SectionTitle('MonniIcon')),
        _Padded(
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              for (final color in [c.brand.green, c.text.tertiary])
                for (final glyph in MonniIconGlyph.values)
                  Column(
                    children: [
                      MonniIcon(glyph, size: 21, color: color),
                      Text(glyph.name, style: caption),
                    ],
                  ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniAddButton')),
        _Padded(
          Row(
            children: [
              MonniAddButton(onPressed: () {}, semanticLabel: 'Registrar'),
              const SizedBox(width: 24),
              const MonniAddButton(onPressed: null, semanticLabel: 'Registrar'),
              const SizedBox(width: 12),
              Text('onPressed: null', style: caption),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniNavItem')),
        _Padded(
          Row(
            children: [
              for (final selected in [true, false])
                SizedBox(
                  width: 92,
                  height: 63,
                  child: MonniNavItem(
                    label: 'Movimientos',
                    glyph: MonniIconGlyph.receipt,
                    selected: selected,
                    onTap: () {},
                  ),
                ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniCategoryTile')),
        _Padded(
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final tone in MonniCategoryTone.values)
                Column(
                  children: [
                    MonniCategoryTile(glyph: MonniIconGlyph.cart, tone: tone),
                    Text(tone.name, style: caption),
                  ],
                ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniSwitch')),
        _Padded(
          Row(
            children: [
              MonniSwitch(
                value: false,
                onChanged: (_) {},
                semanticLabel: 'Off',
              ),
              const SizedBox(width: 16),
              MonniSwitch(value: true, onChanged: (_) {}, semanticLabel: 'On'),
              const SizedBox(width: 16),
              const MonniSwitch(
                value: true,
                onChanged: null,
                semanticLabel: 'Disabled',
              ),
              const SizedBox(width: 12),
              Text('off · on · onChanged: null', style: caption),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniPrimaryButton')),
        _Padded(
          Column(
            children: [
              MonniPrimaryButton(
                label: 'Guardar transacción',
                onPressed: () {},
              ),
              const SizedBox(height: 12),
              const MonniPrimaryButton(
                label: 'Guardar transacción',
                onPressed: null,
              ),
              const SizedBox(height: 12),
              MonniPrimaryButton(
                label: 'Guardar transacción',
                onPressed: () {},
                isLoading: true,
              ),
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniSegmentedControl')),
        for (final selected in [0, 1])
          _Padded(
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MonniSegmentedControl(
                segments: _kindSegments,
                selectedIndex: selected,
                onChanged: (_) {},
              ),
            ),
          ),
        const _Padded(SectionTitle('MonniCategoryOption')),
        _Padded(
          Row(
            children: [
              for (final selected in [false, true]) ...[
                SizedBox(
                  width: 80,
                  child: MonniCategoryOption(
                    label: 'Mercado',
                    glyph: MonniIconGlyph.cart,
                    tone: MonniCategoryTone.green,
                    selected: selected,
                    onTap: () {},
                  ),
                ),
                const SizedBox(width: 16),
              ],
            ],
          ),
        ),
        const _Padded(SectionTitle('MonniAmountInput')),
        const _AmountDemo(text: ''),
        const _AmountDemo(text: '1.344.400'),
        const _AmountDemo(text: '999.999.999.999'),
        const _Padded(
          SectionTitle('MonniFormCard · MonniFormRow · MonniNoteField'),
        ),
        const _Padded(_FormDemo()),
        const _Padded(SectionTitle('MonniBottomSheet')),
        _Padded(
          Builder(
            builder: (context) => MonniPrimaryButton(
              label: 'Abrir hoja',
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (_) => MonniBottomSheet(
                  title: 'Categorías',
                  child: Text('Contenido de la hoja', style: caption),
                ),
              ),
            ),
          ),
        ),
        const _Padded(
          SizedBox(
            height: 160,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: MonniBottomSheet(
                title: 'Categorías',
                child: Text('Contenido de la hoja'),
              ),
            ),
          ),
        ),
        const _Padded(SectionTitle('MonniBottomNav')),
        _Padded(
          Text(
            'One per Figma variant. Tap to try it; "+" shows a snackbar.',
            style: caption,
          ),
        ),
        for (final (index, item) in _navItems.indexed) ...[
          _Padded(Text('Activo=${item.label}', style: caption)),
          _NavDemo(initialIndex: index),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}

/// The selected index lives here, in the example: the bar is stateless.
class _NavDemo extends StatefulWidget {
  const _NavDemo({required this.initialIndex});

  final int initialIndex;

  @override
  State<_NavDemo> createState() => _NavDemoState();
}

class _NavDemoState extends State<_NavDemo> {
  late int _selected = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return MonniBottomNav(
      items: _navItems,
      selectedIndex: _selected,
      onItemSelected: (index) => setState(() => _selected = index),
      onAddPressed: () => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('onAddPressed'))),
      addLabel: 'Registrar',
    );
  }
}

/// The text controller lives here, in the example: the field is stateless.
class _AmountDemo extends StatefulWidget {
  const _AmountDemo({required this.text});

  final String text;

  @override
  State<_AmountDemo> createState() => _AmountDemoState();
}

class _AmountDemoState extends State<_AmountDemo> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MonniAmountInput(
    label: 'Monto',
    currencySymbol: r'$',
    controller: _controller,
  );
}

class _FormDemo extends StatefulWidget {
  const _FormDemo();

  @override
  State<_FormDemo> createState() => _FormDemoState();
}

class _FormDemoState extends State<_FormDemo> {
  bool _fixed = false;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MonniFormCard(
    rows: [
      MonniFormRow(
        glyph: MonniIconGlyph.receipt,
        label: 'Tipo de gasto',
        value: _fixed ? 'Fijo' : 'Variable',
        trailing: MonniSwitch(
          value: _fixed,
          onChanged: (value) => setState(() => _fixed = value),
          semanticLabel: 'Tipo de gasto',
        ),
      ),
      MonniFormRow(
        glyph: MonniIconGlyph.calendar,
        label: 'Fecha',
        value: 'Hoy, 4 de noviembre',
        trailing: const MonniIcon(MonniIconGlyph.chevron, size: 17),
        onTap: () {},
      ),
      const MonniFormRow(
        glyph: MonniIconGlyph.house,
        label: 'Sin trailing',
        value: 'Solo texto',
      ),
      MonniNoteField(
        label: 'Nota',
        placeholder: '¿Algo que quieras recordar?',
        controller: _note,
        maxLength: 140,
      ),
    ],
  );
}
