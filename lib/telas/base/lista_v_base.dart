import 'package:flutter/material.dart';

class ListaVBase extends StatefulWidget {
  const ListaVBase({super.key});

  @override
  State<ListaVBase> createState() => _ListaVBaseState();
}

class _ListaVBaseState extends State<ListaVBase> {
  var aluno, data, ocorrencia, turma, escola;
  late int index;

  @override
  void initState() {
    super.initState();
    // Aqui você pode inicializar variáveis ou fazer chamadas iniciais
    // Exemplo: aluno = fetchAlunoData();
    index = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(10.0),
            clipBehavior: Clip.hardEdge,
            child: Container(
              height: 500,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey[300]!, width: 1.0),
                borderRadius: BorderRadius.circular(10.0),
                boxShadow: [
                  BoxShadow(
                    // ignore: deprecated_member_use
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 2,
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Theme(
                data: Theme.of(context).copyWith(
                  highlightColor: Colors.transparent,
                  splashFactory: InkRipple.splashFactory,
                ),
                child: ListView.separated(
                  itemCount: index,
                  padding: EdgeInsets.all(10.0),
                  itemBuilder: (context, index) {
                    return Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        title: Text('Ocorrência $index'),
                        subtitle: Text('Descrição da ocorrência $index'),
                        onTap: () {
                          // Navigator.push(context, newMethod(index));
                        },
                        hoverColor: Colors.blue[50],
                        focusColor: Colors.blue[100],
                        // ignore: deprecated_member_use
                        splashColor: Colors.blue.withOpacity(0.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                      ),
                    );
                  },
                  separatorBuilder: (context, index) =>
                      Divider(color: Colors.grey[200], height: 1),
                ),
              ),
            ),
          ),
          // Outros widgets
        ],
      ),
    );
  }

  MaterialPageRoute<dynamic> newMethod(int ocorrencianum) {
    return MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text('Detalhes da Ocorrência$ocorrencianum')),
        body: Center(child: Text('Detalhes da ocorrência aqui')),
      ),
    );
  }
}
