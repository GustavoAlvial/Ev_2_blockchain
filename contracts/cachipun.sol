// SPDX-License-Identifier: GPL-3.0  
pragma solidity >=0.7.0 <0.9.0;  
contract Cachipun {     
    //Opciones disponibles     
    enum Accion {         
        Piedra,         
        Papel,         
        Tijera,         
        Ninguno     
    }     
    //Fases del juego     
    enum EstadoJuego {         
        EsperandoJugadores,         
        Revelacion,         
        Finalizacion     
    }     
    //Direcciones de los jugadores     
    address payable public jugador1;     
    address payable public jugador2;     
    //Movimientos recibidos(como hash)     
    bytes32 public commit1;     
    bytes32 public commit2;     
    //Movimientos revelados     
    Accion public movJugador1;    
    Accion public movJugador2;     
    //Confirmación de revelación     
    bool public revJugador1;     
    bool public revJugador2;     
    //Monto de apuesta     
    uint256 public montoApuesta;     
    //Tiempo límite para revelar     
    uint256 public deadlineRevelacion;     
    //Control de la fase de juego     
    EstadoJuego public estadoJuego;     
    //Ventana de tiempo para apostar     
    uint256 constant tiempo_limite = 300 seconds;      
    //Función para unirse al juego e indicar acción     
    function unirseAlJuego(bytes32 _commitHash) external payable {        
        require(             
        estadoJuego == EstadoJuego.EsperandoJugadores,             
        "Juego iniciado"         
        );         
        require(msg.value > 0, "Se requiere una apuesta.");         
        //Jugador 1         
        if(jugador1 == address(0)) {             
            jugador1 = payable(msg.sender);             
            commit1 = _commitHash;             
            montoApuesta = msg.value;         
        }         
        //Jugador 2         
        else {             
            require(jugador2 == address(0), "Puestos completados");             
            require(                 
                msg.sender != jugador1,                 
                "No puedes jugar contra uno mismo"             
            );             
            require(                 
                msg.value == montoApuesta,                 
                "El monto de apuesta debe ser igual"             
            );             
            jugador2 = payable(msg.sender);             
            commit2 = _commitHash;              
            estadoJuego = EstadoJuego.Revelacion;             
            deadlineRevelacion = block.timestamp + tiempo_limite;         
        } 
    }    
    //Función para determinar el ganador     
    function determinarGanador() internal {        
        uint256 premioTotal = address(this).balance;        
        if(movJugador1 == movJugador2) {             
            jugador1.transfer(montoApuesta);             
            jugador2.transfer(montoApuesta);         
        }         
        else if(         
            (movJugador1 == Accion.Piedra && movJugador2 == Accion.Tijera) ||             
            (movJugador1 == Accion.Papel && movJugador2 == Accion.Piedra) ||             
            (movJugador1 == Accion.Tijera && movJugador2 == Accion.Papel)         
        ) {             
            jugador1.transfer(premioTotal);         
        }         
        else {             
            jugador2.transfer(premioTotal);         
        }         
        estadoJuego = EstadoJuego.Finalizacion;     
    }     
    //Función para revelar el movimiento     
    function revelarAccion(uint _accion, string memory _secreto) external {         
        require(             
            estadoJuego == EstadoJuego.Revelacion,             
            "No estamos en fase de revelacion"         
        );         
        require(             
            block.timestamp <= deadlineRevelacion,             
            "Tiempo para definir accion expirado"         
        );         
        require(             
            _accion >= 0 && _accion <= 2,             
            "Accion invalido"         
        );         
        bytes32 hash = keccak256(abi.encodePacked(_accion, _secreto));         
        //Jugador 1         
        if(msg.sender == jugador1) {             
            require(!revJugador1, "Movimiento ya revelado(Jugador 1)");             
            require(hash == commit1, "Revelacion no valida(Jugador 1)");              
            movJugador1 = Accion(_accion);             
            revJugador1 = true;         
        }         
        //Jugador 2         
        else if(msg.sender == jugador2) {             
            require(!revJugador2, "Movimiento ya revelado(Jugador 2)");             
            require(hash == commit2, "Revelacion no valida(Jugador 2");              
            movJugador2 = Accion(_accion);             
            revJugador2 = true;         
        }         
        else {            
            revert("Jugador no valido");         
        }         
        if(revJugador1 && revJugador2) {             
            determinarGanador();         
        }     
    }     
    //Función para el manejo de timeouts     
    function timeout() external {         
        require(             
            estadoJuego == EstadoJuego.Revelacion,             
            "No se esta en fase de revelacion"         
        );         
        require(             
            block.timestamp > deadlineRevelacion,             
             "Aun no finaliza el tiempo para revelar"         
        );         
        uint256 premioTotal = address(this).balance;         
        if(revJugador1 && !revJugador2) {             
            jugador1.transfer(premioTotal);         
        }         
        else if(!revJugador1 && revJugador2) {             
            jugador2.transfer(premioTotal);         
        }         
        else if(!revJugador1 && !revJugador2) {             
            jugador1.transfer(montoApuesta);             
            jugador2.transfer(montoApuesta);         
        }         
        estadoJuego = EstadoJuego.Finalizacion;     
    }     
    //Función auxiliar para testing
    function getHash(uint _accion, string memory _secreto) public pure returns(bytes32) {         
        return keccak256(abi.encodePacked(_accion, _secreto));     
    } 
}